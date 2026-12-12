import 'package:flutter_test/flutter_test.dart';
import 'package:smart_delivery_organizer/features/scanning/domain/extraction/recipient_extractor.dart';

void main() {
  const r = RecipientExtractor();

  test('the line right before the street line is the name', () {
    final lines = ['Ana Exemplo', 'Rua Teste 1', '1000-001 Lisboa'];
    final res = r.extract(lines, streetLine: 1);
    expect(res, const RecipientResult(name: 'Ana Exemplo', line: 0));
  });

  test('text after a recipient marker is the name', () {
    final lines = [
      'Destinatário: Rui Fictício',
      'Rua Teste 1',
      '1000-001 Lisboa',
    ];
    final res = r.extract(lines, streetLine: 1);
    expect((res.name, res.ambiguous), ('Rui Fictício', false));
  });

  test('the line after a bare marker is the name', () {
    final lines = ['Para:', 'Marta Modelo', 'Rua Teste 1', '1000-001 Lisboa'];
    final res = r.extract(lines, streetLine: 2);
    expect((res.name, res.line, res.ambiguous), ('Marta Modelo', 1, false));
  });

  test('carrier noise between name and street is skipped', () {
    final lines = ['Ana Exemplo', 'Tel 912000000', 'Rua Teste 1'];
    final res = r.extract(lines, streetLine: 2);
    expect(res.name, 'Ana Exemplo');
  });

  test('rejects digits, carrier words, codes, streets and single words', () {
    for (final line in [
      'DPD Classic',
      'Predict 2 kg',
      'NIF 999999990',
      'Ref ABC123',
      'PT LIS 01',
      'PTLIS',
      'Lisboa',
      'Rua Teste',
      'Ana Exemplo 2',
      'Pickup Point',
    ]) {
      expect(r.isNameLine(line), isFalse, reason: line);
    }
    expect(r.isNameLine('ANA EXEMPLO'), isTrue);
    expect(r.isNameLine('Empresa Fictícia, Lda'), isTrue);
  });

  test('marker and street disagree: marker wins, flagged ambiguous', () {
    final lines = [
      'Destinatário:',
      'Empresa Fictícia Lda',
      'Ana Exemplo',
      'Rua Teste 1',
      '1000-001 Lisboa',
    ];
    final res = r.extract(lines, streetLine: 3);
    expect((res.name, res.ambiguous), ('Empresa Fictícia Lda', true));
  });

  test('a sender marker above is not used for the recipient', () {
    final lines = [
      'Remetente: Loja Fictícia',
      'Av. Modelo 50',
      '4000-123 Porto',
    ];
    final res = r.extract(lines, streetLine: 1);
    expect(res.name, isNull);
  });

  test('the recipient marker of a previous address is not reused', () {
    final lines = [
      'Para: Ana Exemplo',
      'Rua Teste 1',
      '1000-001 Lisboa',
      'DPD Classic',
      'Av. Modelo 50',
    ];
    final res = r.extract(lines, streetLine: 4);
    expect(res.name, isNull);
  });

  test('nothing usable yields null, never a guess', () {
    expect(r.extract(['DPD Classic', '1000-001 Lisboa']).name, isNull);
    expect(r.extract(const []).name, isNull);
  });
}
