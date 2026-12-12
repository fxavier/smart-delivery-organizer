import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_delivery_organizer/core/errors/app_exception.dart';
import 'package:smart_delivery_organizer/features/scanning/data/ml_kit_ocr_service.dart';
import 'package:smart_delivery_organizer/features/scanning/domain/ocr_result.dart';

class _MockTextRecognizer extends Mock implements TextRecognizer {}

class _FakeInputImage extends Fake implements InputImage {}

TextLine _line(String text, Rect box, {double? confidence}) => TextLine(
  text: text,
  elements: const [],
  boundingBox: box,
  recognizedLanguages: const [],
  cornerPoints: const [],
  confidence: confidence,
  angle: null,
);

void main() {
  setUpAll(() => registerFallbackValue(_FakeInputImage()));

  group('mapRecognizedText', () {
    test('keeps full text verbatim and maps blocks, lines and boxes', () {
      final recognized = RecognizedText(
        text: 'MARIA SILVA\nRUA DO OURO 12',
        blocks: [
          TextBlock(
            text: 'MARIA SILVA\nRUA DO OURO 12',
            lines: [
              _line(
                'MARIA SILVA',
                const Rect.fromLTRB(1, 2, 30, 10),
                confidence: 0.9,
              ),
              _line('RUA DO OURO 12', const Rect.fromLTRB(1, 12, 40, 20)),
            ],
            boundingBox: const Rect.fromLTRB(1, 2, 40, 20),
            recognizedLanguages: const [],
            cornerPoints: const [],
          ),
        ],
      );

      expect(
        mapRecognizedText(recognized),
        const OcrResult(
          fullText: 'MARIA SILVA\nRUA DO OURO 12',
          blocks: [
            OcrBlock(
              bounds: TextBounds(1, 2, 40, 20),
              lines: [
                OcrLine(
                  text: 'MARIA SILVA',
                  bounds: TextBounds(1, 2, 30, 10),
                  confidence: 0.9,
                ),
                OcrLine(
                  text: 'RUA DO OURO 12',
                  bounds: TextBounds(1, 12, 40, 20),
                ),
              ],
            ),
          ],
        ),
      );
    });

    test('empty recognition maps to empty result', () {
      expect(
        mapRecognizedText(RecognizedText(text: '', blocks: const [])),
        const OcrResult(fullText: '', blocks: []),
      );
    });
  });

  group('MlKitOcrService', () {
    late _MockTextRecognizer recognizer;
    late MlKitOcrService service;

    setUp(() {
      recognizer = _MockTextRecognizer();
      service = MlKitOcrService(recognizer: recognizer);
    });

    test('recognize returns the mapped result', () async {
      when(
        () => recognizer.processImage(any()),
      ).thenAnswer((_) async => RecognizedText(text: 'X', blocks: const []));

      expect(
        await service.recognize('/tmp/label.jpg'),
        const OcrResult(fullText: 'X', blocks: []),
      );
    });

    test('platform failures are wrapped in OcrFailureException', () {
      when(
        () => recognizer.processImage(any()),
      ).thenThrow(PlatformException(code: 'error'));

      expect(
        service.recognize('/tmp/label.jpg'),
        throwsA(isA<OcrFailureException>()),
      );
    });

    test('dispose closes the recognizer', () async {
      when(() => recognizer.close()).thenAnswer((_) async {});

      await service.dispose();

      verify(() => recognizer.close()).called(1);
    });
  });
}
