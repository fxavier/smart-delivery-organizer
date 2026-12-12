import 'package:flutter_test/flutter_test.dart';
import 'package:smart_delivery_organizer/features/scanning/domain/extraction/postal_code_extractor.dart';

void main() {
  const p = PostalCodeExtractor();

  group('matchLine', () {
    test('reads code and locality from one line', () {
      expect(p.matchLine('1000-001 Lisboa')?.code, '1000-001');
      expect(
        p.matchLine('1000-001 Lisboa'),
        const PostalCodeMatch('1000-001', 'Lisboa'),
      );
    });

    test('tolerates space, en-dash and surrounding text', () {
      expect(p.matchLine('4000 123 Porto')?.code, '4000-123');
      expect(p.matchLine('3000–456 Coimbra')?.code, '3000-456');
      expect(
        p.matchLine('CP: 2780-010  Oeiras '),
        const PostalCodeMatch('2780-010', 'Oeiras'),
      );
      expect(p.matchLine('8000-999 - Vila Fictícia, ')?.city, 'Vila Fictícia');
    });

    test('repairs O for 0 only when unambiguous', () {
      expect(p.matchLine('1OOO-OO1 Lisboa')?.code, isNull);
      expect(p.matchLine('1O00-001 Lisboa')?.code, '1000-001');
      expect(p.matchLine('1O00 001 Lisboa'), isNull);
    });

    test('rejects invalid or embedded numbers', () {
      expect(p.matchLine('0123-456 Lisboa'), isNull);
      expect(p.matchLine('Tel 912345678'), isNull);
      expect(p.matchLine('REF 12345-6789'), isNull);
      expect(p.matchLine('Ana Exemplo'), isNull);
    });

    test('space-separated digits that belong to a phone are not codes', () {
      expect(p.matchLine('Tel 21 1234 567'), isNull);
      expect(p.matchLine('Telemóvel: 9123 456'), isNull);
      expect(p.matchLine('Contacto 21 1234 567'), isNull);
      expect(p.matchLine('1234 567 89'), isNull);
      expect(p.matchLine('Tlm 1000-001 Lisboa')?.code, '1000-001');
    });

    test('code with no locality yields a null city', () {
      expect(p.matchLine('1000-001'), const PostalCodeMatch('1000-001', null));
    });
  });

  group('extract', () {
    test('single code is chosen without ambiguity', () {
      final r = p.extract(['Ana Exemplo', 'Rua Teste 1', '1000-001 Lisboa']);
      expect(
        r,
        const PostalCodeResult(
          match: PostalCodeMatch('1000-001', 'Lisboa'),
          line: 2,
        ),
      );
    });

    test('no code found yields an empty result', () {
      expect(p.extract(['Ana Exemplo', 'Rua Teste 1']).match, isNull);
    });

    test('recipient marker wins over a sender address printed first', () {
      final r = p.extract([
        'Remetente: Loja Fictícia Lda',
        'Av. Modelo 50',
        '4000-123 Porto',
        'Destinatário:',
        'Ana Exemplo',
        'Rua Teste 1',
        '1000-001 Lisboa',
      ]);
      expect((r.match?.code, r.ambiguous), ('1000-001', false));
    });

    test('recipient marker wins even when the sender comes last', () {
      final r = p.extract([
        'Para: Ana Exemplo',
        'Rua Teste 1',
        '1000-001 Lisboa',
        'De: Loja Fictícia Lda',
        'Av. Modelo 50',
        '4000-123 Porto',
      ]);
      expect((r.match?.code, r.ambiguous), ('1000-001', false));
    });

    test('a sender marker alone excludes the sender code', () {
      final r = p.extract([
        'Remetente: Loja Fictícia Lda',
        'Av. Modelo 50',
        '4000-123 Porto',
        'Ana Exemplo',
        'Rua Teste 1',
        '1000-001 Lisboa',
      ]);
      expect((r.match?.code, r.ambiguous), ('1000-001', false));
    });

    test('several codes and no markers: last one, flagged ambiguous', () {
      final r = p.extract(['4000-123 Porto', 'Ana Exemplo', '1000-001 Lisboa']);
      expect((r.match?.code, r.line, r.ambiguous), ('1000-001', 2, true));
    });

    test('several codes and no markers: largest block wins, still flagged', () {
      final r = p.extract(
        ['1000-001 Lisboa', '4000-123 Porto'],
        blockAreas: [5000, 900],
      );
      expect((r.match?.code, r.ambiguous), ('1000-001', true));
    });

    test('a section also ends at an OCR block boundary', () {
      const lines = [
        'Remetente: Loja Fictícia Lda',
        'Ana Exemplo',
        'Rua Teste 1',
        '1000-001 Lisboa',
      ];
      expect(p.extract(lines, blocks: [0, 1, 1, 1]).match?.code, '1000-001');
    });

    test('the same code twice is not ambiguous', () {
      final r = p.extract(['1000-001 Lisboa', '1000-001 LISBOA']);
      expect(r.ambiguous, isFalse);
    });
  });
}
