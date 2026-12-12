import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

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

  /// Back to the live barcode camera (e.g. "Ler outra encomenda").
  Future<void> resumeScanning() async {
    emit(const ScannerScanning());
    await _barcodeCamera.start();
  }

  /// True while a detected value is being checked against the repository.
  bool _lookingUp = false;

  Future<void> _onBarcode(DetectedBarcode barcode) async {
    if (state is! ScannerScanning || _lookingUp) return;
    if (!_seen.add(barcode.value)) return;
    _lookingUp = true;
    final Object? existing;
    try {
      existing = await _parcels.findByTrackingNumber(barcode.value);
    } finally {
      _lookingUp = false;
    }
    final detected = ScannerBarcodeDetected(
      trackingNumber: barcode.value,
      format: barcode.format,
      isDuplicate: existing != null,
    );
    if (detected.isDuplicate) {
      emit(detected);
      await _scanLogs.add(
        trackingNumber: barcode.value,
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
    if (_pending == null) return;
    await _barcodeCamera.stop();
    await _labelCamera.open();
    emit(const ScannerCapturingLabel());
  }

  Future<void> captureLabel() async {
    final pending = _pending;
    if (pending == null) return;
    final path = await _labelCamera.capture();
    await _labelCamera.close();
    emit(const ScannerProcessingOcr());
    ExtractedParcelData? extracted;
    try {
      extracted = _extractor.extract(await _ocr.recognize(path));
    } on Object catch (e) {
      // Any OCR/extraction failure (including an extractor bug) must never
      // discard the parcel: the courier continues with an empty form.
      await _scanLogs.add(
        trackingNumber: pending.trackingNumber,
        status: ScanStatus.ocrFailed,
        errorMessage: '$e',
      );
    } finally {
      await _deleteFile(path);
    }
    if (extracted != null) {
      await _scanLogs.add(
        trackingNumber: pending.trackingNumber,
        status: ScanStatus.success,
      );
    }
    _complete(pending, extracted);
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

  @override
  Future<void> close() async {
    await _detections.cancel();
    return super.close();
  }
}
