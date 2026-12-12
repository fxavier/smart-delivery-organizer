import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/app_exception.dart';
import '../../parcels/domain/parcel_repository.dart';
import '../data/camera/barcode_camera.dart';
import '../data/camera/label_camera.dart';
import '../domain/extraction/extracted_parcel_data.dart';
import '../domain/extraction/parcel_data_extractor.dart';
import '../domain/ocr_service.dart';
import '../domain/scan_draft.dart';
import '../domain/scan_log.dart';
import '../domain/scan_log_repository.dart';
import 'scanner_state.dart';

/// Orchestrates one scanning session: barcode → (label photo → OCR) → draft.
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
    _detections = _barcodeCamera.detections.listen(_onBarcode);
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
  ScannerBarcodeDetected? _pending;

  /// Barcode values already handled in this session; re-reads are ignored.
  final Set<String> _seen = {};

  /// Starts the barcode camera. Call once the preview is in the tree.
  Future<void> start() => _startBarcodeCamera();

  /// Back to the live barcode camera (e.g. "Ler outra encomenda").
  Future<void> resumeScanning() async {
    emit(const ScannerScanning());
    await _startBarcodeCamera();
  }

  Future<void> _startBarcodeCamera() async {
    try {
      await _barcodeCamera.start();
    } on AppException catch (e) {
      _fail(e);
    }
  }

  /// Permission denial needs the phone settings; other camera errors may
  /// succeed on retry. A pending tracking number is kept either way.
  void _fail(AppException error) => emit(
    ScannerFailure(
      error,
      recoverable: error is! CameraPermissionDeniedException,
      pendingTrackingNumber: _pending?.trackingNumber,
    ),
  );

  /// True while a tracking number is being checked against the repository.
  bool _lookingUp = false;

  Future<void> _onBarcode(DetectedBarcode barcode) async {
    if (state is! ScannerScanning || _lookingUp) return;
    if (!_seen.add(barcode.value)) return;
    await _checkTracking(barcode.value, barcode.format);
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
      await _scanLogs.add(
        trackingNumber: tracking,
        status: ScanStatus.duplicate,
      );
      return;
    }
    _pending = detected;
    emit(detected);
  }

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
    final extracted = await _readLabel(pending.trackingNumber, path);
    // An OCR failure was already logged as ocrFailed.
    if (extracted != null) await _logSuccess(pending);
    _complete(pending, extracted);
  }

  /// "Continuar sem foto": the form starts empty, the parcel is kept.
  Future<void> continueWithoutPhoto() async {
    final pending = _pending;
    if (pending == null || state is ScannerProcessingOcr) return;
    await _labelCamera.close();
    await _logSuccess(pending);
    _complete(pending, null);
  }

  /// OCR + extraction. Null on any failure (including an extractor bug): a
  /// failed read never discards the parcel. The photo is always deleted.
  Future<ExtractedParcelData?> _readLabel(String tracking, String path) async {
    try {
      return _extractor.extract(await _ocr.recognize(path));
    } on Object catch (e) {
      await _scanLogs.add(
        trackingNumber: tracking,
        status: ScanStatus.ocrFailed,
        errorMessage: '$e',
      );
      return null;
    } finally {
      await _deleteFile(path);
    }
  }

  Future<void> _logSuccess(ScannerBarcodeDetected pending) => _scanLogs.add(
    trackingNumber: pending.trackingNumber,
    status: ScanStatus.success,
  );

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

  @override
  Future<void> close() async {
    await _detections.cancel();
    return super.close();
  }
}

final _trackingPattern = RegExp(r'^[A-Z0-9]{6,40}$');

/// Normalises a typed tracking number: trimmed, uppercase, 6–40 letters or
/// digits. Returns null when invalid.
String? parseTrackingNumber(String raw) {
  final value = raw.trim().toUpperCase();
  return _trackingPattern.hasMatch(value) ? value : null;
}
