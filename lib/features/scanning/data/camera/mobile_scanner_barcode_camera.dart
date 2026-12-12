import 'package:flutter/widgets.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/errors/app_exception.dart';
import '../../domain/camera/barcode_camera.dart';

/// Linear and common 2D symbologies seen on carrier labels (DPD labels
/// commonly carry Code 128, but no carrier-specific format is assumed).
const supportedBarcodeFormats = <BarcodeFormat>[
  BarcodeFormat.code128,
  BarcodeFormat.code39,
  BarcodeFormat.code93,
  BarcodeFormat.codabar,
  BarcodeFormat.ean13,
  BarcodeFormat.ean8,
  BarcodeFormat.itf14,
  BarcodeFormat.upcA,
  BarcodeFormat.upcE,
  BarcodeFormat.dataMatrix,
  BarcodeFormat.qrCode,
  BarcodeFormat.pdf417,
];

/// [BarcodeCamera] backed by mobile_scanner. The screen starts/stops it
/// explicitly (autoStart off) so the camera can be handed over to the label
/// camera; app lifecycle is handled by the screen, not the widget.
class MobileScannerBarcodeCamera implements BarcodeCamera {
  MobileScannerBarcodeCamera()
    : controller = MobileScannerController(
        autoStart: false,
        detectionSpeed: DetectionSpeed.noDuplicates,
        formats: supportedBarcodeFormats,
      );

  final MobileScannerController controller;

  @override
  Stream<DetectedBarcode> get detections =>
      controller.barcodes
          .map(firstDetectedBarcode)
          .where((b) => b != null)
          .cast<DetectedBarcode>();

  /// No-op while a start is already in progress (e.g. the app resumes while
  /// the permission prompt of the first start is still open); that start
  /// reports its own outcome.
  @override
  Future<void> start() async {
    if (controller.value.isStarting) return;
    try {
      await controller.start();
    } on MobileScannerException catch (e) {
      throw mapMobileScannerException(e);
    }
    // Platform start failures are reported on the state, not thrown.
    final error = controller.value.error;
    if (error != null) throw mapMobileScannerException(error);
  }

  @override
  Future<void> stop() => controller.stop();

  /// No-op until the camera is initialised (the controller throws then).
  @override
  Future<void> toggleTorch() async {
    if (!controller.value.isInitialized) return;
    await controller.toggleTorch();
  }

  @override
  Future<void> dispose() => controller.dispose();

  /// Live preview; must be in the tree before [start] completes.
  Widget buildPreview(BuildContext context) =>
      MobileScanner(controller: controller);
}

DetectedBarcode? firstDetectedBarcode(BarcodeCapture capture) {
  for (final barcode in capture.barcodes) {
    final value = barcode.rawValue;
    if (value != null && value.isNotEmpty) {
      return DetectedBarcode(value, barcode.format.name);
    }
  }
  return null;
}

AppException mapMobileScannerException(MobileScannerException e) => switch (e
    .errorCode) {
  MobileScannerErrorCode.permissionDenied =>
    const CameraPermissionDeniedException(),
  _ => CameraUnavailableException(e.toString()),
};
