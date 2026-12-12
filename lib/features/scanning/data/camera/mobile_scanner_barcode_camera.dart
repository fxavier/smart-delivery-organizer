import 'package:flutter/widgets.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/errors/app_exception.dart';
import '../../domain/camera/barcode_camera.dart';

/// Linear symbologies only (DPD labels commonly carry Code 128, but no
/// carrier-specific format is assumed). 2D codes (QR, Data Matrix, PDF417)
/// are excluded because they can carry the recipient's address.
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
];

/// [BarcodeCamera] backed by mobile_scanner. The screen starts/stops it
/// explicitly (autoStart off) so the camera can be handed over to the label
/// camera; app lifecycle is handled by the screen, not the widget.
class MobileScannerBarcodeCamera implements BarcodeCamera {
  MobileScannerBarcodeCamera({MobileScannerController? controller})
    : controller =
          controller ??
          MobileScannerController(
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

  /// The start in flight, if any. A second [start] joins it; [stop] waits
  /// for it so a stop can never overtake a start on the platform.
  Future<void>? _starting;

  @override
  Future<void> start() =>
      _starting ??= _start().whenComplete(() => _starting = null);

  Future<void> _start() async {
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
  Future<void> stop() async {
    final starting = _starting;
    if (starting != null) {
      try {
        await starting;
      } on Object {
        // The starter reports its own failure; we only need it finished.
      }
    }
    await controller.stop();
  }

  /// No-op until the camera is initialised (the controller throws then).
  @override
  Future<void> toggleTorch() async {
    if (!controller.value.isInitialized) return;
    await controller.toggleTorch();
  }

  @override
  Future<void> dispose() => controller.dispose();

  /// Live preview; must be in the tree before [start] completes. Detection
  /// is limited to [scanWindow] (Android/iOS/macOS; not supported on web).
  Widget buildPreview(BuildContext context, Rect scanWindow) =>
      MobileScanner(controller: controller, scanWindow: scanWindow);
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
