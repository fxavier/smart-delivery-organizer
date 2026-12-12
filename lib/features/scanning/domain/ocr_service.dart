import 'ocr_result.dart';

/// On-device text recognition. Implementations must not use the network.
abstract interface class OcrService {
  /// Throws [OcrFailureException] on failure. Does NOT delete [imagePath];
  /// the caller owns the temporary file.
  Future<OcrResult> recognize(String imagePath);

  Future<void> dispose();
}
