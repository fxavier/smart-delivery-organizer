import 'dart:ui';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../../../core/errors/app_exception.dart';
import '../domain/ocr_result.dart';
import '../domain/ocr_service.dart';

/// On-device OCR with Google ML Kit (Latin script, bundled model, no network).
///
/// Recognition runs in the native ML Kit pipeline, off the Flutter UI
/// isolate: the Dart side only awaits a platform-channel call, so the UI
/// stays responsive while a label is processed.
///
/// Line confidence is reported by ML Kit on Android only; on iOS it is null.
class MlKitOcrService implements OcrService {
  MlKitOcrService({TextRecognizer? recognizer})
    : _recognizer =
          recognizer ?? TextRecognizer(script: TextRecognitionScript.latin);

  final TextRecognizer _recognizer;

  @override
  Future<OcrResult> recognize(String imagePath) async {
    try {
      final recognized = await _recognizer.processImage(
        InputImage.fromFilePath(imagePath),
      );
      return mapRecognizedText(recognized);
    } on Exception catch (e) {
      throw OcrFailureException('$e');
    }
  }

  @override
  Future<void> dispose() => _recognizer.close();
}

/// Pure mapping from the ML Kit model to the domain [OcrResult].
OcrResult mapRecognizedText(RecognizedText recognized) => OcrResult(
  fullText: recognized.text,
  blocks: [
    for (final block in recognized.blocks)
      OcrBlock(
        bounds: _bounds(block.boundingBox),
        lines: [
          for (final line in block.lines)
            OcrLine(
              text: line.text,
              bounds: _bounds(line.boundingBox),
              confidence: line.confidence,
            ),
        ],
      ),
  ],
);

TextBounds _bounds(Rect r) => TextBounds(r.left, r.top, r.right, r.bottom);
