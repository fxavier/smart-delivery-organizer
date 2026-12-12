import 'package:equatable/equatable.dart';

/// Axis-aligned box in image pixel coordinates (pure Dart; no dart:ui).
class TextBounds extends Equatable {
  const TextBounds(this.left, this.top, this.right, this.bottom);
  final double left;
  final double top;
  final double right;
  final double bottom;

  @override
  List<Object?> get props => [left, top, right, bottom];
}

class OcrLine extends Equatable {
  const OcrLine({required this.text, this.bounds, this.confidence});
  final String text;
  final TextBounds? bounds;

  /// 0..1 when the platform reports it (ML Kit: Android only); else null.
  final double? confidence;

  @override
  List<Object?> get props => [text, bounds, confidence];
}

class OcrBlock extends Equatable {
  const OcrBlock({required this.lines, this.bounds});
  final List<OcrLine> lines;
  final TextBounds? bounds;

  String get text => lines.map((l) => l.text).join('\n');

  @override
  List<Object?> get props => [lines, bounds];
}

/// Raw OCR output. [fullText] is preserved verbatim.
class OcrResult extends Equatable {
  const OcrResult({required this.fullText, required this.blocks});
  final String fullText;
  final List<OcrBlock> blocks;

  @override
  List<Object?> get props => [fullText, blocks];
}
