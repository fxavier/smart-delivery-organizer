import 'package:equatable/equatable.dart';

/// A barcode value read by the scanner. [format] is the decoder's format
/// name (e.g. `code128`). The value is a tracking number only — addresses
/// are never parsed from it.
class DetectedBarcode extends Equatable {
  const DetectedBarcode(this.value, this.format);
  final String value;
  final String format;

  @override
  List<Object?> get props => [value, format];
}

/// Live barcode scanning camera (port; adapter in data/camera). Implementations
/// throw [AppException]
/// subtypes only (CameraPermissionDeniedException / CameraUnavailableException).
abstract interface class BarcodeCamera {
  /// Detections while running. Stream errors are per-frame decode failures.
  Stream<DetectedBarcode> get detections;

  Future<void> start();

  /// Releases the camera so another camera user can open it.
  Future<void> stop();

  Future<void> toggleTorch();

  Future<void> dispose();
}
