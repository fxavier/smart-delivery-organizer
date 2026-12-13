import '../ocr_result.dart';
import 'address_extractor.dart';
import 'extracted_parcel_data.dart';
import 'floor_extractor.dart';
import 'postal_code_extractor.dart';
import 'recipient_extractor.dart';

/// Combines the field extractors over an OCR result. Pure Dart.
///
/// Order: recipient postal code → street line above it → name line above the
/// street; floor/entrance come from the street line's remainder and the lines
/// between street and postal code. Missing → null plus a warning.
class ParcelDataExtractor {
  const ParcelDataExtractor();

  static const _postal = PostalCodeExtractor();
  static const _address = AddressExtractor();
  static const _recipient = RecipientExtractor();
  static const _floors = FloorExtractor();

  /// Lines read below this confidence make the parcel require review.
  static const lowConfidence = 0.6;

  static const _ambiguousAddress = 'Morada ambígua — confirme';
  static const _ambiguousDoorOrFloor =
      'Número de porta ou andar ambíguo — confirme';
  static const _missing = {
    ExtractionField.recipientName: 'Destinatário não encontrado',
    ExtractionField.street: 'Rua não encontrada',
    ExtractionField.buildingNumber: 'Número de porta não encontrado',
    ExtractionField.postalCode: 'Código postal não encontrado',
    ExtractionField.city: 'Localidade não encontrada',
  };

  ExtractedParcelData extract(OcrResult ocr) {
    final lines = _lines(ocr);
    final texts = [for (final l in lines) l.text];
    final blocks = [for (final l in lines) l.block];
    final pc = _postal.extract(
      texts,
      blockAreas: [for (final l in lines) l.area],
      blocks: blocks,
    );
    final street = _address.find(texts, postalLine: pc.line, blocks: blocks);
    final name = _recipient.extract(
      texts,
      streetLine: street?.line,
      postalLine: pc.line,
    );

    final detailLines = [
      if (street != null && pc.line != null)
        for (var i = street.line + 1; i < pc.line!; i++) i,
    ];
    final details = [
      if (street != null) street.address.remainder,
      for (final i in detailLines) texts[i],
    ];
    final floors = details.map(_floors.extract).toList();
    // Bairro: the address section only (below the name, up to 2 lines above
    // the street, down to the postal line), so a sender's bairro is ignored.
    final end = pc.line ?? (street == null ? null : street.line + 1);
    final from = [
      (name.line ?? -1) + 1,
      (street?.line ?? end ?? 0) - 2,
    ].reduce((a, b) => a > b ? a : b);
    final neighbourhood =
        end == null
            ? null
            : [
              for (var i = from; i < end; i++) _address.neighbourhood(texts[i]),
            ].nonNulls.firstOrNull;
    final used = [pc.line, street?.line, name.line, ...detailLines].nonNulls;

    final fields = <ExtractionField, String?>{
      ExtractionField.recipientName: name.name,
      ExtractionField.street: street?.address.street,
      ExtractionField.buildingNumber: street?.address.buildingNumber,
      ExtractionField.postalCode: pc.match?.code,
      ExtractionField.city: pc.match?.city,
    };
    return ExtractedParcelData(
      recipientName: name.name,
      street: street?.address.street,
      buildingNumber: street?.address.buildingNumber,
      postalCode: pc.match?.code,
      city: pc.match?.city,
      floor: floors.map((f) => f.floor).nonNulls.firstOrNull,
      apartment: floors.map((f) => f.apartment).nonNulls.firstOrNull,
      entrance:
          street?.address.entrance ??
          details.map(_address.entrance).nonNulls.firstOrNull,
      neighbourhood: neighbourhood,
      rawText: ocr.fullText,
      warnings: [
        for (final e in _missing.entries)
          if (fields[e.key] == null)
            ExtractionWarning(e.key, WarningKind.missing, e.value),
        if (pc.ambiguous)
          const ExtractionWarning(
            ExtractionField.postalCode,
            WarningKind.ambiguous,
            _ambiguousAddress,
          ),
        if (street?.ambiguous ?? false)
          const ExtractionWarning(
            ExtractionField.street,
            WarningKind.ambiguous,
            _ambiguousAddress,
          ),
        if (street?.address.ambiguousNumber ?? false) ...const [
          ExtractionWarning(
            ExtractionField.buildingNumber,
            WarningKind.ambiguous,
            _ambiguousDoorOrFloor,
          ),
          ExtractionWarning(
            ExtractionField.floor,
            WarningKind.ambiguous,
            _ambiguousDoorOrFloor,
          ),
        ],
        if (floors.map((f) => f.floor).nonNulls.toSet().length > 1)
          const ExtractionWarning(
            ExtractionField.floor,
            WarningKind.ambiguous,
            'Andar ambíguo — confirme',
          ),
        if (floors.map((f) => f.apartment).nonNulls.toSet().length > 1)
          const ExtractionWarning(
            ExtractionField.apartment,
            WarningKind.ambiguous,
            'Porta ambígua — confirme',
          ),
        if (name.ambiguous)
          const ExtractionWarning(
            ExtractionField.recipientName,
            WarningKind.ambiguous,
            'Destinatário ambíguo — confirme',
          ),
        if (used.any((i) => (lines[i].confidence ?? 1) < lowConfidence))
          const ExtractionWarning(
            null,
            WarningKind.lowConfidence,
            'Confiança baixa na leitura',
          ),
      ],
    );
  }

  /// Non-blank lines from OCR blocks (with block area for layout hints);
  /// falls back to [OcrResult.fullText] lines when there are no blocks.
  static List<_Line> _lines(OcrResult ocr) {
    if (ocr.blocks.isEmpty) {
      return [
        for (final t in ocr.fullText.split(RegExp(r'\r?\n')))
          if (t.trim().isNotEmpty) _Line(t, null, null, 0),
      ];
    }
    return [
      for (final (i, b) in ocr.blocks.indexed)
        for (final l in b.lines)
          if (l.text.trim().isNotEmpty)
            _Line(l.text, l.confidence, _area(b.bounds), i),
    ];
  }

  static double? _area(TextBounds? b) =>
      b == null ? null : (b.right - b.left) * (b.bottom - b.top);
}

class _Line {
  const _Line(this.text, this.confidence, this.area, this.block);
  final String text;
  final double? confidence;
  final double? area;

  /// OCR block index; every fullText line shares block 0.
  final int block;
}
