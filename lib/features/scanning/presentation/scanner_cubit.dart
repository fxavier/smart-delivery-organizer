import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/app_exception.dart';
import '../../parcels/domain/parcel_repository.dart';
import '../domain/camera/barcode_camera.dart';
import '../domain/camera/label_camera.dart';
import '../domain/extraction/extracted_parcel_data.dart';
import '../domain/extraction/parcel_data_extractor.dart';
import '../domain/ocr_service.dart';
import '../domain/scan_draft.dart';
import '../domain/scan_log.dart';
import '../domain/scan_log_repository.dart';
import 'scanner_state.dart';

/// Orchestrates one scanning session: barcode → (label photo → OCR) → draft.
///
/// * The parcel in progress lives only in the state ([ScannerState.pending]).
/// * Every camera operation (barcode start/stop, label open/capture/close,
///   disposal) runs through one sequential queue, so no two overlap and the
///   barcode camera is always stopped before the label camera opens.
/// * In-flight states (opening, capturing photo, OCR) accept no actions. An
///   operation re-checks, inside the queue, that its state is still current
///   (not paused, cancelled or closed) and releases the camera otherwise.
/// * The cubit owns both cameras for the screen's lifetime; [close] releases
///   them. Nothing is persisted here except scan logs.
class ScannerCubit extends Cubit<ScannerState> {
  ScannerCubit({
    required BarcodeCamera barcodeCamera,
    required LabelCamera labelCamera,
    required OcrService ocrService,
    required ParcelDataExtractor extractor,
    required ParcelRepository parcelRepository,
    required ScanLogRepository scanLogRepository,
    required Future<void> Function(String path) deleteFile,
  }) : _barcodeCamera = barcodeCamera,
       _labelCamera = labelCamera,
       _ocr = ocrService,
       _extractor = extractor,
       _parcels = parcelRepository,
       _scanLogs = scanLogRepository,
       _deleteFile = deleteFile,
       super(const ScannerScanning()) {
    _detections = _barcodeCamera.detections.listen(
      _onBarcode,
      onError: _onBarcodeError,
    );
  }

  final BarcodeCamera _barcodeCamera;
  final LabelCamera _labelCamera;
  final OcrService _ocr;
  final ParcelDataExtractor _extractor;
  final ParcelRepository _parcels;
  final ScanLogRepository _scanLogs;
  final Future<void> Function(String path) _deleteFile;
  late final StreamSubscription<DetectedBarcode> _detections;

  /// Tail of the camera queue (single writer of camera state).
  Future<void> _cameraQueue = Future<void>.value();

  /// Tracking numbers already handled in this session; re-reads are ignored.
  final Set<String> _seen = {};

  /// True while a tracking number is being checked against the repository.
  bool _lookingUp = false;

  bool _barcodeFailureLogged = false;

  /// Hashes of rejected (non-tracking) values already logged this session.
  final Set<int> _rejectedHashes = {};

  /// Set when [close] starts, so in-flight operations stand down.
  bool _closing = false;

  // ---------------------------------------------------------------- scanning

  /// Starts the barcode camera. Call once the preview is in the tree.
  Future<void> start() => _startBarcodeCamera();

  /// Back to the live barcode camera (e.g. "Ler outra encomenda"). A parcel
  /// left mid-workflow is logged as cancelled and may be scanned again.
  Future<void> resumeScanning() async {
    final s = state;
    if (s is ScannerScanning ||
        s is ScannerCapturingPhoto ||
        s is ScannerProcessingOcr ||
        s is ScannerCompleted) {
      return;
    }
    final read = s.pending;
    emit(const ScannerScanning());
    if (read != null) {
      _seen.remove(read.trackingNumber);
      await _log(ScanStatus.cancelled, trackingNumber: read.trackingNumber);
    }
    await _camera(_closeLabelCamera);
    await _startBarcodeCamera();
  }

  Future<void> toggleTorch() => _barcodeCamera.toggleTorch();

  /// The barcode start queued or running, if any; later requests join it.
  Future<void>? _barcodeStart;

  Future<void> _startBarcodeCamera() =>
      _barcodeStart ??= _queueBarcodeStart().whenComplete(
        () => _barcodeStart = null,
      );

  Future<void> _queueBarcodeStart() async {
    try {
      await _camera(() async {
        // Decided inside the queue: start only if scanning is still wanted.
        if (_wantsScanner) await _barcodeCamera.start();
      });
    } on Object catch (e) {
      if (_wantsScanner) _fail(_cameraError(e), read: null);
    }
  }

  bool get _wantsScanner => !_closing && state is ScannerScanning;

  Future<void> _onBarcode(DetectedBarcode barcode) async {
    if (state is! ScannerScanning || _lookingUp) return;
    // A barcode is only ever a tracking number. Anything else (e.g. text
    // that could hold an address) is dropped and never logged.
    final tracking = parseTrackingNumber(barcode.value);
    if (tracking == null) {
      emit(const ScannerScanning(invalidBarcodeRead: true));
      // Logged once per distinct value. Only a hash is kept, never the text.
      if (_rejectedHashes.add(barcode.value.hashCode)) {
        await _log(
          ScanStatus.barcodeFailed,
          errorMessage: 'not_a_tracking_number',
        );
      }
      return;
    }
    if (!_seen.add(tracking)) return;
    await _checkTracking(TrackingRead(tracking, barcode.format));
  }

  Future<void> _onBarcodeError(Object error) async {
    if (_barcodeFailureLogged) return;
    _barcodeFailureLogged = true;
    await _log(ScanStatus.barcodeFailed, errorMessage: 'decode_error');
  }

  /// Typed tracking number (unreadable barcode). Nothing changes unless the
  /// result is [ManualEntryResult.accepted].
  Future<ManualEntryResult> submitManualTracking(String raw) async {
    final tracking = parseTrackingNumber(raw);
    if (tracking == null) return ManualEntryResult.invalid;
    if (_lookingUp || !_acceptsManualEntry) {
      return ManualEntryResult.unavailable;
    }
    _seen.add(tracking);
    await _checkTracking(TrackingRead(tracking));
    return ManualEntryResult.accepted;
  }

  /// Mirrors where the screen offers "Introduzir manualmente".
  bool get _acceptsManualEntry => switch (state) {
    ScannerScanning() => true,
    ScannerBarcodeDetected(:final isDuplicate) => isDuplicate,
    ScannerFailure(:final read) => read == null,
    _ => false,
  };

  Future<void> _checkTracking(TrackingRead read) async {
    _lookingUp = true;
    final Object? existing;
    try {
      existing = await _parcels.findByTrackingNumber(read.trackingNumber);
    } on Object catch (e) {
      _seen.remove(read.trackingNumber); // not handled yet: allow a retry
      if (!_closing) {
        _fail(
          e is AppException ? e : DatabaseException('${e.runtimeType}'),
          read: null,
        );
        // No live scanning behind a failure; retry restarts it.
        await _camera(_stopBarcodeCamera);
      }
      return;
    } finally {
      _lookingUp = false;
    }
    if (_closing) return;
    final detected = ScannerBarcodeDetected(
      read,
      isDuplicate: existing != null,
    );
    emit(detected);
    // The scanner pauses while the courier decides what to do next.
    await _camera(_stopBarcodeCamera);
    if (detected.isDuplicate) {
      await _log(ScanStatus.duplicate, trackingNumber: read.trackingNumber);
    }
  }

  // ----------------------------------------------------------- label photo

  /// "Fotografar etiqueta": hands the camera over — the barcode scanner is
  /// fully stopped before the label camera is initialised.
  Future<void> openLabelCamera() async {
    final read = switch (state) {
      ScannerBarcodeDetected(:final read, isDuplicate: false) => read,
      ScannerFailure(:final read?) => read,
      _ => null,
    };
    if (read == null) return;
    final opening = ScannerOpeningLabelCamera(read);
    emit(opening);
    try {
      await _camera(() async {
        await _barcodeCamera.stop();
        await _labelCamera.open();
        // Decided inside the queue, so nothing can slip in between.
        if (_isCurrent(opening)) {
          emit(ScannerCapturingLabel(read));
        } else {
          await _closeLabelCamera(); // paused, cancelled or closed meanwhile
        }
      });
    } on Object catch (e) {
      await _camera(_closeLabelCamera);
      if (_isCurrent(opening)) _fail(_cameraError(e), read: read);
    }
  }

  /// "Tirar foto": takes the photo, releases the camera, reads it on-device.
  Future<void> captureLabel() async {
    final s = state;
    if (s is! ScannerCapturingLabel) return;
    final read = s.read;
    final capturing = ScannerCapturingPhoto(read);
    emit(capturing);

    final String path;
    try {
      path = await _camera(() async {
        try {
          return await _labelCamera.capture();
        } finally {
          await _closeLabelCamera();
        }
      });
    } on Object catch (e) {
      if (_isCurrent(capturing)) _fail(_cameraError(e), read: read);
      return;
    }
    if (!_isCurrent(capturing)) {
      await _deletePhoto(path);
      return;
    }

    final processing = ScannerProcessingOcr(read);
    emit(processing);
    final (extracted, error) = await _readLabel(path);
    // Interrupted (screen closed) while reading: already logged cancelled.
    if (!_isCurrent(processing)) return;
    _complete(read, extracted);
    if (error != null) {
      await _log(
        ScanStatus.ocrFailed,
        trackingNumber: read.trackingNumber,
        errorMessage: 'ocr_failed:${error.runtimeType}',
      );
    } else {
      await _log(ScanStatus.success, trackingNumber: read.trackingNumber);
    }
  }

  /// "Continuar sem foto": the form starts empty, the parcel is kept.
  Future<void> continueWithoutPhoto() async {
    final read = switch (state) {
      ScannerBarcodeDetected(:final read, isDuplicate: false) => read,
      ScannerCapturingLabel(:final read) => read,
      ScannerFailure(:final read?) => read,
      _ => null,
    };
    if (read == null) return;
    _complete(read, null); // synchronous: a second tap finds Completed
    await _camera(_closeLabelCamera);
    await _log(ScanStatus.success, trackingNumber: read.trackingNumber);
  }

  /// OCR + extraction. Any failure — including an extractor bug — yields a
  /// null result plus the error, so a failed read never discards the parcel.
  /// The temporary photo is always deleted.
  Future<(ExtractedParcelData?, Object?)> _readLabel(String path) async {
    try {
      return (_extractor.extract(await _ocr.recognize(path)), null);
    } on Object catch (e) {
      return (null, e);
    } finally {
      await _deletePhoto(path);
    }
  }

  void _complete(TrackingRead read, ExtractedParcelData? data) => emit(
    ScannerCompleted(
      ScanDraft(
        trackingNumber: read.trackingNumber,
        barcodeFormat: read.format,
        extracted: data,
      ),
    ),
  );

  // ------------------------------------------------------------- lifecycle

  /// App backgrounded: release whichever camera is held. An open in flight
  /// sees the state change and releases the label camera when it returns.
  Future<void> onAppPaused() async {
    switch (state) {
      case ScannerScanning() || ScannerFailure():
        await _camera(_stopBarcodeCamera);
      case ScannerOpeningLabelCamera(:final read):
        emit(ScannerBarcodeDetected(read, isDuplicate: false));
      case ScannerCapturingLabel(:final read):
        emit(ScannerBarcodeDetected(read, isDuplicate: false));
        await _camera(_closeLabelCamera);
      default:
        break; // photo capture closes the camera itself; OCR holds none
    }
  }

  /// App foregrounded: restart scanning, or retry after the courier may have
  /// granted the camera permission in the phone settings.
  Future<void> onAppResumed() async {
    switch (state) {
      case ScannerScanning():
        await _startBarcodeCamera();
      case ScannerFailure(error: CameraPermissionDeniedException(), read: null):
        await resumeScanning();
      default:
        break;
    }
  }

  /// Interrupted mid-workflow → logged cancelled; both cameras released
  /// after any camera operation in flight has finished.
  @override
  Future<void> close() async {
    _closing = true;
    final read = state.pending;
    if (read != null) {
      await _log(ScanStatus.cancelled, trackingNumber: read.trackingNumber);
    }
    await _detections.cancel();
    await _camera(() async {
      await _closeLabelCamera();
      try {
        await _barcodeCamera.dispose();
      } on Object {
        // Already released; nothing else to do on the way out.
      }
    });
    return super.close();
  }

  // ---------------------------------------------------------------- helpers

  /// Runs [operation] after every previously queued camera operation.
  Future<T> _camera<T>(Future<T> Function() operation) {
    final result = _cameraQueue.then((_) => operation());
    _cameraQueue = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  bool _isCurrent(ScannerState s) => !_closing && identical(state, s);

  Future<void> _stopBarcodeCamera() async {
    try {
      await _barcodeCamera.stop();
    } on Object {
      // Stopping is best effort; a later start reports real problems.
    }
  }

  /// Never throws: a failing release must not strand the workflow.
  Future<void> _closeLabelCamera() async {
    try {
      await _labelCamera.close();
    } on Object {
      // The controller is dropped either way.
    }
  }

  /// Never throws: a failing delete must not strand the workflow.
  Future<void> _deletePhoto(String path) async {
    try {
      await _deleteFile(path);
    } on Object {
      // Best effort; the file lives in the app's temporary directory.
    }
  }

  AppException _cameraError(Object e) =>
      e is AppException ? e : CameraUnavailableException('${e.runtimeType}');

  /// Permission denial needs the phone settings; other errors may succeed on
  /// retry. [read] keeps a tracking number the courier can still use.
  void _fail(AppException error, {required TrackingRead? read}) => emit(
    ScannerFailure(
      error,
      recoverable: error is! CameraPermissionDeniedException,
      read: read,
    ),
  );

  /// Scan logs are an audit trail; failing to write one must not block the
  /// courier's workflow.
  Future<void> _log(
    ScanStatus status, {
    String? trackingNumber,
    String? errorMessage,
  }) async {
    try {
      await _scanLogs.add(
        trackingNumber: trackingNumber,
        status: status,
        errorMessage: errorMessage,
      );
    } on Object {
      // Audit only; the scan itself is unaffected.
    }
  }

  @override
  void emit(ScannerState state) {
    if (!isClosed) super.emit(state);
  }
}

enum ManualEntryResult {
  accepted,

  /// Not a tracking number (see [parseTrackingNumber]).
  invalid,

  /// A read is in progress or manual entry is not offered in this state.
  unavailable,
}

/// Letters, digits and '%' only — no spaces or punctuation, so address-like
/// text never passes. '%' is allowed because DPD's main Code 128 value is
/// reportedly a 28-character string with a '%' prefix and an embedded postal
/// code. UNVERIFIED: the real DPD format must be confirmed against physical
/// labels. The value is stored as read and never parsed for address data.
final _trackingPattern = RegExp(r'^[A-Z0-9%]{6,40}$');

/// Normalises a tracking number (typed or scanned): trimmed, uppercase,
/// 6–40 characters from [A-Z0-9%]. Returns null when invalid.
String? parseTrackingNumber(String raw) {
  final value = raw.trim().toUpperCase();
  return _trackingPattern.hasMatch(value) ? value : null;
}
