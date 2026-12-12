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
/// Camera ownership is sequential: the barcode camera is stopped before the
/// label camera opens, and the label camera is closed right after capture.
/// The cubit owns both cameras for the lifetime of the screen and releases
/// them in [close]. Nothing is persisted here except scan logs.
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

  /// The tracking number the courier may proceed with (never a duplicate).
  /// Non-null means a parcel is mid-workflow.
  ScannerBarcodeDetected? _pending;

  /// Barcode values already handled in this session; re-reads are ignored.
  final Set<String> _seen = {};

  /// True while a tracking number is being checked against the repository.
  bool _lookingUp = false;

  bool _barcodeFailureLogged = false;

  // ---------------------------------------------------------------- scanning

  /// Starts the barcode camera. Call once the preview is in the tree.
  Future<void> start() => _startBarcodeCamera();

  /// Back to the live barcode camera (e.g. "Ler outra encomenda"). A parcel
  /// left mid-workflow is logged as cancelled.
  Future<void> resumeScanning() async {
    await _cancelPending();
    emit(const ScannerScanning());
    await _startBarcodeCamera();
  }

  Future<void> toggleTorch() => _barcodeCamera.toggleTorch();

  Future<void> _startBarcodeCamera() async {
    try {
      await _barcodeCamera.start();
    } on AppException catch (e) {
      _fail(e);
    }
  }

  Future<void> _onBarcode(DetectedBarcode barcode) async {
    if (state is! ScannerScanning || _lookingUp) return;
    // A barcode is only ever a tracking number. Anything else (e.g. text
    // that could hold an address) is dropped and never logged.
    final tracking = parseTrackingNumber(barcode.value);
    if (tracking == null) {
      emit(const ScannerScanning(invalidBarcodeRead: true));
      await _log(
        ScanStatus.barcodeFailed,
        errorMessage: 'not_a_tracking_number',
      );
      return;
    }
    if (!_seen.add(tracking)) return;
    await _checkTracking(tracking, barcode.format);
  }

  Future<void> _onBarcodeError(Object error) async {
    if (_barcodeFailureLogged) return;
    _barcodeFailureLogged = true;
    await _log(ScanStatus.barcodeFailed, errorMessage: 'decode_error');
  }

  /// Typed tracking number (unreadable barcode). Returns false, without any
  /// state change, when the value is invalid (see [parseTrackingNumber]).
  Future<bool> submitManualTracking(String raw) async {
    final tracking = parseTrackingNumber(raw);
    if (tracking == null) return false;
    if (_lookingUp || !_acceptsManualEntry) return false;
    _seen.add(tracking);
    await _checkTracking(tracking, null);
    return true;
  }

  bool get _acceptsManualEntry => switch (state) {
    ScannerScanning() || ScannerFailure() => true,
    ScannerBarcodeDetected(:final isDuplicate) => isDuplicate,
    _ => false,
  };

  Future<void> _checkTracking(String tracking, String? format) async {
    _lookingUp = true;
    final Object? existing;
    try {
      existing = await _parcels.findByTrackingNumber(tracking);
    } on AppException catch (e) {
      _seen.remove(tracking); // not handled yet: allow a retry
      _fail(e);
      return;
    } finally {
      _lookingUp = false;
    }
    final detected = ScannerBarcodeDetected(
      trackingNumber: tracking,
      format: format,
      isDuplicate: existing != null,
    );
    if (detected.isDuplicate) {
      emit(detected);
      await _log(ScanStatus.duplicate, trackingNumber: tracking);
      return;
    }
    _pending = detected;
    emit(detected);
  }

  // ----------------------------------------------------------- label photo

  /// Hands the camera over: the barcode scanner is fully stopped before the
  /// label camera is initialised.
  Future<void> openLabelCamera() async {
    if (_pending == null || state is ScannerCapturingLabel) return;
    try {
      await _barcodeCamera.stop();
      await _labelCamera.open();
    } on AppException catch (e) {
      _fail(e);
      return;
    }
    emit(const ScannerCapturingLabel());
  }

  /// Takes the label photo, releases the camera, then reads it on-device.
  Future<void> captureLabel() async {
    final pending = _pending;
    if (pending == null || state is! ScannerCapturingLabel) return;
    final String path;
    try {
      path = await _labelCamera.capture();
    } on AppException catch (e) {
      await _labelCamera.close();
      _fail(e);
      return;
    }
    await _labelCamera.close();
    emit(const ScannerProcessingOcr());

    final (extracted, error) = await _readLabel(path);
    // Interrupted (screen closed) while reading: already logged cancelled.
    if (!identical(_pending, pending)) return;
    if (error != null) {
      await _log(
        ScanStatus.ocrFailed,
        trackingNumber: pending.trackingNumber,
        errorMessage: '$error',
      );
    } else {
      await _log(ScanStatus.success, trackingNumber: pending.trackingNumber);
    }
    _complete(pending, extracted);
  }

  /// "Continuar sem foto": the form starts empty, the parcel is kept.
  Future<void> continueWithoutPhoto() async {
    final pending = _pending;
    if (pending == null || state is ScannerProcessingOcr) return;
    await _labelCamera.close();
    await _log(ScanStatus.success, trackingNumber: pending.trackingNumber);
    _complete(pending, null);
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
      await _deleteFile(path);
    }
  }

  void _complete(ScannerBarcodeDetected pending, ExtractedParcelData? data) {
    _pending = null;
    emit(
      ScannerCompleted(
        ScanDraft(
          trackingNumber: pending.trackingNumber,
          barcodeFormat: pending.format,
          extracted: data,
        ),
      ),
    );
  }

  // ------------------------------------------------------------- lifecycle

  /// App backgrounded: release whichever camera is held.
  Future<void> onAppPaused() async {
    switch (state) {
      case ScannerScanning() || ScannerBarcodeDetected():
        await _barcodeCamera.stop();
      case ScannerCapturingLabel():
        await _labelCamera.close();
        final pending = _pending;
        if (pending != null) emit(pending);
      default:
        break;
    }
  }

  /// App foregrounded: restart the live preview, or retry after the courier
  /// may have granted the camera permission in the phone settings.
  Future<void> onAppResumed() async {
    switch (state) {
      case ScannerScanning() || ScannerBarcodeDetected():
        await _startBarcodeCamera();
      case ScannerFailure(error: CameraPermissionDeniedException())
          when _pending == null:
        await resumeScanning();
      default:
        break;
    }
  }

  /// Interrupted mid-workflow → logged cancelled; both cameras released.
  @override
  Future<void> close() async {
    await _cancelPending();
    await _detections.cancel();
    await _labelCamera.close();
    await _barcodeCamera.dispose();
    return super.close();
  }

  // ---------------------------------------------------------------- helpers

  /// Permission denial needs the phone settings; other errors may succeed on
  /// retry. A pending tracking number is kept either way.
  void _fail(AppException error) => emit(
    ScannerFailure(
      error,
      recoverable: error is! CameraPermissionDeniedException,
      pendingTrackingNumber: _pending?.trackingNumber,
    ),
  );

  Future<void> _cancelPending() async {
    final pending = _pending;
    if (pending == null) return;
    _pending = null;
    await _log(ScanStatus.cancelled, trackingNumber: pending.trackingNumber);
  }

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
    } on AppException {
      // Audit only; the scan itself is unaffected.
    }
  }

  @override
  void emit(ScannerState state) {
    if (!isClosed) super.emit(state);
  }
}

final _trackingPattern = RegExp(r'^[A-Z0-9]{6,40}$');

/// Normalises a typed tracking number: trimmed, uppercase, 6–40 letters or
/// digits. Returns null when invalid.
String? parseTrackingNumber(String raw) {
  final value = raw.trim().toUpperCase();
  return _trackingPattern.hasMatch(value) ? value : null;
}
