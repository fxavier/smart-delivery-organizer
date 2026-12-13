import 'package:flutter_test/flutter_test.dart';
import 'package:smart_delivery_organizer/features/scanning/domain/extraction/extracted_parcel_data.dart';
import 'package:smart_delivery_organizer/features/scanning/domain/extraction/parcel_data_extractor.dart';
import 'package:smart_delivery_organizer/features/scanning/domain/ocr_result.dart';

void main() {
  const x = ParcelDataExtractor();

  test('reads every field from a plain label', () {
    const text = 'Ana Exemplo\nRua da Sofia, n.º 100 3º Esq\n3000-389 Coimbra';
    final r = x.extract(const OcrResult(fullText: text, blocks: []));
    expect(
      r,
      const ExtractedParcelData(
        recipientName: 'Ana Exemplo',
        street: 'Rua da Sofia',
        buildingNumber: '100',
        postalCode: '3000-389',
        city: 'Coimbra',
        floor: '3',
        apartment: 'ESQ',
        rawText: text,
      ),
    );
  });

  // All names, addresses and references below are synthetic.

  OcrBlock block(
    List<String> lines, {
    TextBounds? bounds,
    double? confidence,
  }) => OcrBlock(
    lines: [for (final t in lines) OcrLine(text: t, confidence: confidence)],
    bounds: bounds,
  );

  OcrResult ocr(List<OcrBlock> blocks) =>
      OcrResult(fullText: blocks.map((b) => b.text).join('\n'), blocks: blocks);

  List<WarningKind> kinds(ExtractedParcelData r, ExtractionField? f) => [
    for (final w in r.warnings)
      if (w.field == f) w.kind,
  ];

  test('sender and recipient on one label: recipient block is used', () {
    final r = x.extract(
      ocr([
        block([
          'Remetente: Loja Fictícia Lda',
          'Av. Modelo 50',
          '4000-123 Porto',
        ]),
        block(['DPD Classic', '1,5 kg', 'Ref: 0099-TESTE']),
        block([
          'Destinatário:',
          'Marta Modelo',
          'Travessa do Teste 7, Entrada B',
          '2.º Dto',
          '1000-001 Lisboa',
        ]),
      ]),
    );
    expect(r.recipientName, 'Marta Modelo');
    expect(r.street, 'Travessa do Teste');
    expect(r.buildingNumber, '7');
    expect(r.entrance, 'Entrada B');
    expect((r.floor, r.apartment), ('2', 'DTO'));
    expect((r.postalCode, r.city), ('1000-001', 'Lisboa'));
    expect(r.warnings, isEmpty);
    expect(r.requiresReview, isFalse);
  });

  test('two addresses without markers: larger block wins, flagged', () {
    const sender = ['Loja Fictícia Lda', 'Av. Modelo 50', '4000-123 Porto'];
    const recipient = [
      'Rui Fictício',
      'Rua Inventada 12A R/C Frente',
      '2780-010 Oeiras',
    ];
    final r = x.extract(
      ocr([
        block(sender, bounds: const TextBounds(0, 0, 200, 60)),
        block(recipient, bounds: const TextBounds(0, 100, 600, 300)),
      ]),
    );
    expect(r.recipientName, 'Rui Fictício');
    expect((r.street, r.buildingNumber), ('Rua Inventada', '12A'));
    expect((r.floor, r.apartment), ('RC', 'FRENTE'));
    expect((r.postalCode, r.city), ('2780-010', 'Oeiras'));
    expect(kinds(r, ExtractionField.postalCode), [WarningKind.ambiguous]);
    expect(r.warnings.first.message, 'Morada ambígua — confirme');
  });

  test('noisy all-caps OCR still reads a valid code', () {
    const text = 'RUI FICTICIO\nAV. FICTICIA, 12-14 1º\n1O00-001 LISBOA';
    final r = x.extract(const OcrResult(fullText: text, blocks: []));
    expect(r.recipientName, 'RUI FICTICIO');
    expect((r.street, r.buildingNumber), ('AV. FICTICIA', '12-14'));
    expect(r.floor, '1');
    expect((r.postalCode, r.city), ('1000-001', 'LISBOA'));
    expect(r.rawText, text);
  });

  test('missing fields stay null and are reported in pt-PT', () {
    const text = 'DPD Classic\nAna Exemplo\nRua Teste s/n';
    final r = x.extract(const OcrResult(fullText: text, blocks: []));
    expect((r.recipientName, r.street), ('Ana Exemplo', 'Rua Teste'));
    expect((r.buildingNumber, r.postalCode, r.city), (null, null, null));
    expect((r.floor, r.apartment, r.entrance), (null, null, null));
    expect(
      r.warnings,
      containsAll(const [
        ExtractionWarning(
          ExtractionField.buildingNumber,
          WarningKind.missing,
          'Número de porta não encontrado',
        ),
        ExtractionWarning(
          ExtractionField.postalCode,
          WarningKind.missing,
          'Código postal não encontrado',
        ),
        ExtractionWarning(
          ExtractionField.city,
          WarningKind.missing,
          'Localidade não encontrada',
        ),
      ]),
    );
    expect(r.warnings, hasLength(3));
  });

  test('a code without locality reports only the city as missing', () {
    const text = 'Ana Exemplo\nRua Teste 1\n1000-001';
    final r = x.extract(const OcrResult(fullText: text, blocks: []));
    expect(r.postalCode, '1000-001');
    expect(r.warnings, const [
      ExtractionWarning(
        ExtractionField.city,
        WarningKind.missing,
        'Localidade não encontrada',
      ),
    ]);
  });

  test('empty OCR yields no values and every required field missing', () {
    final r = x.extract(const OcrResult(fullText: '', blocks: []));
    expect(r, isA<ExtractedParcelData>());
    expect(r.rawText, '');
    expect(r.warnings.map((w) => w.field), [
      ExtractionField.recipientName,
      ExtractionField.street,
      ExtractionField.buildingNumber,
      ExtractionField.postalCode,
      ExtractionField.city,
    ]);
    expect(r.warnings.every((w) => w.kind == WarningKind.missing), isTrue);
  });

  test('a low-confidence line that was used flags the parcel', () {
    final r = x.extract(
      ocr([
        block(['Ana Exemplo', 'Rua Teste 1'], confidence: 0.95),
        block(['1000-001 Lisboa'], confidence: 0.4),
      ]),
    );
    expect(r.postalCode, '1000-001');
    expect(r.warnings, const [
      ExtractionWarning(
        null,
        WarningKind.lowConfidence,
        'Confiança baixa na leitura',
      ),
    ]);
  });

  test('a low-confidence line that was not used does not flag it', () {
    const address = ['Ana Exemplo', 'Rua Teste 1', '1000-001 Lisboa'];
    final r = x.extract(
      ocr([
        block(['DPD Predict 0099'], confidence: 0.2),
        block(address, confidence: 0.9),
      ]),
    );
    expect(r.warnings, isEmpty);
  });

  test('rawText is the OCR full text verbatim, even with blocks', () {
    const raw = '  Ana Exemplo\r\nRua Teste 1\n\n1000-001 Lisboa  ';
    final r = x.extract(
      OcrResult(
        fullText: raw,
        blocks: [
          block(['Ana Exemplo', 'Rua Teste 1', '1000-001 Lisboa']),
        ],
      ),
    );
    expect(r.rawText, raw);
    expect(r.recipientName, 'Ana Exemplo');
  });

  test('door number that may be a floor requires review', () {
    for (final street in ['Rua Teste 2 Dto', 'Rua Teste 10 3 A']) {
      final text = 'Ana Exemplo\n$street\n1000-001 Lisboa';
      final r = x.extract(OcrResult(fullText: text, blocks: const []));
      expect(
        [for (final w in r.warnings) (w.field, w.kind)],
        [
          (ExtractionField.buildingNumber, WarningKind.ambiguous),
          (ExtractionField.floor, WarningKind.ambiguous),
        ],
        reason: street,
      );
    }
  });

  test('a one-line sender block does not swallow the recipient block', () {
    final r = x.extract(
      ocr([
        block(['Remetente: Loja Fictícia Lda']),
        block(['Ana Exemplo', 'Rua Teste 1', '1000-001 Lisboa']),
      ]),
    );
    expect((r.recipientName, r.street), ('Ana Exemplo', 'Rua Teste'));
    expect((r.postalCode, r.city), ('1000-001', 'Lisboa'));
    expect(r.warnings, isEmpty);
  });

  test('a marker alone in its block applies to the next block', () {
    final r = x.extract(
      ocr([
        block(['Loja Fictícia Lda', 'Av. Modelo 50', '4000-123 Porto']),
        block(['Destinatário:']),
        block(['Ana Exemplo', 'Rua Teste 1', '1000-001 Lisboa']),
      ]),
    );
    expect((r.postalCode, r.recipientName), ('1000-001', 'Ana Exemplo'));
    expect(r.warnings, isEmpty);
  });

  test('conflicting floor or apartment across lines requires review', () {
    const text = 'Ana Exemplo\nRua Teste 10 3º Esq\n2.º Dto\n1000-001 Lisboa';
    final r = x.extract(const OcrResult(fullText: text, blocks: []));
    expect(
      [for (final w in r.warnings) (w.field, w.kind)],
      [
        (ExtractionField.floor, WarningKind.ambiguous),
        (ExtractionField.apartment, WarningKind.ambiguous),
      ],
    );
  });

  test('the same floor repeated on two lines is not a conflict', () {
    const text = 'Ana Exemplo\nRua Teste 10 3º Esq\n3.º andar\n1000-001 Lisboa';
    final r = x.extract(const OcrResult(fullText: text, blocks: []));
    expect((r.floor, r.apartment), ('3', 'ESQ'));
    expect(r.warnings, isEmpty);
  });

  group('marked sections across OCR blocks', () {
    test('a recipient address split into one block per line', () {
      final r = x.extract(
        ocr([
          block(['Destinatário:']),
          block(['Ana Exemplo']),
          block(['Rua Teste 10']),
          block(['1000-001 Lisboa']),
          block(['Loja Fictícia Lda', 'Av Modelo 5', '4000-123 Porto']),
        ]),
      );
      expect(
        (r.recipientName, r.street, r.buildingNumber),
        ('Ana Exemplo', 'Rua Teste', '10'),
      );
      expect((r.postalCode, r.city), ('1000-001', 'Lisboa'));
      expect(r.warnings, isEmpty);
    });

    test('a sender marker in its own block still covers its address', () {
      final r = x.extract(
        ocr([
          block(['Ana Exemplo', 'Rua Teste 10', '1000-001 Lisboa']),
          block(['Remetente: Loja Fictícia Lda']),
          block(['Av Modelo 5', '4000-123 Porto']),
        ]),
      );
      expect((r.recipientName, r.street), ('Ana Exemplo', 'Rua Teste'));
      expect(r.postalCode, '1000-001');
      expect(r.warnings, isEmpty);
    });

    test('one-line sender then recipient, from fullText only', () {
      const text =
          'Remetente: Loja Fictícia Lda\nAna Exemplo\nRua Teste 1\n1000-001 Lisboa';
      final r = x.extract(const OcrResult(fullText: text, blocks: []));
      expect((r.recipientName, r.street), ('Ana Exemplo', 'Rua Teste'));
      expect((r.postalCode, r.city), ('1000-001', 'Lisboa'));
      expect(r.warnings, isEmpty);
    });
  });

  group('neighbourhood', () {
    test('reads a bairro line between street and postal code', () {
      const text =
          'Ana Exemplo\nRua das Flores 12 1º Dto\nBairro da Boavista\n'
          '1000-001 Lisboa';
      final r = x.extract(const OcrResult(fullText: text, blocks: []));
      expect(r.neighbourhood, 'Bairro da Boavista');
      expect(r.recipientName, 'Ana Exemplo');
      expect((r.street, r.buildingNumber), ('Rua das Flores', '12'));
      expect((r.floor, r.apartment), ('1', 'DTO'));
      expect(r.warnings, isEmpty);
    });

    test('a bairro line above the street is not the recipient', () {
      const text = 'Ana Exemplo\nBairro Alto\nRua da Rosa 5\n1200-001 Lisboa';
      final r = x.extract(const OcrResult(fullText: text, blocks: []));
      expect(r.neighbourhood, 'Bairro Alto');
      expect(r.recipientName, 'Ana Exemplo');
    });

    test('a bairro on the street line', () {
      const text = 'Ana Exemplo\nRua A 10, Bairro Azul\n1000-001 Lisboa';
      final r = x.extract(const OcrResult(fullText: text, blocks: []));
      expect(r.neighbourhood, 'Bairro Azul');
      expect((r.street, r.buildingNumber), ('Rua A', '10'));
      expect(r.warnings, isEmpty);
    });

    test('no bairro on the label → null, no warning', () {
      const text = 'Ana Exemplo\nRua A 10\n1000-001 Lisboa';
      final r = x.extract(const OcrResult(fullText: text, blocks: []));
      expect(r.neighbourhood, isNull);
      expect(r.warnings, isEmpty);
    });

    test("the sender's bairro is ignored", () {
      const text =
          'Remetente: Loja Exemplo Lda\nBairro Comercial\nRua B 1\n'
          '4000-001 Porto\nDestinatário:\nAna Exemplo\nRua A 10\n'
          '1000-001 Lisboa';
      final r = x.extract(const OcrResult(fullText: text, blocks: []));
      expect(r.neighbourhood, isNull);
      expect(r.city, 'Lisboa');
    });
  });
}
