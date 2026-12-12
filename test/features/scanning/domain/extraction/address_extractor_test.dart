import 'package:flutter_test/flutter_test.dart';
import 'package:smart_delivery_organizer/features/scanning/domain/extraction/address_extractor.dart';

void main() {
  const a = AddressExtractor();

  group('parse', () {
    test('splits street from door number', () {
      expect(a.parse('Rua da Sofia, n.º 100')?.street, 'Rua da Sofia');
    });

    test('door number in its common spellings', () {
      final cases = {
        'Rua da Sofia, n.º 100': ('Rua da Sofia', '100'),
        'Rua da Sofia nº 100': ('Rua da Sofia', '100'),
        'Rua Exemplo 100A': ('Rua Exemplo', '100A'),
        'Av. Fictícia, 12-14': ('Av. Fictícia', '12-14'),
        'Travessa do Teste 7': ('Travessa do Teste', '7'),
        'Lg. Imaginário, 3': ('Lg. Imaginário', '3'),
        'Praça Inventada N.º 21': ('Praça Inventada', '21'),
        'Estrada Nacional Falsa 5': ('Estrada Nacional Falsa', '5'),
        'Alameda dos Testes, 40': ('Alameda dos Testes', '40'),
        'Beco Sem Saída 2': ('Beco Sem Saída', '2'),
        'Calçada do Exemplo 15': ('Calçada do Exemplo', '15'),
        'Urbanização Modelo, Lote 4': ('Urbanização Modelo', '4'),
        'R. Teste 9': ('R. Teste', '9'),
      };
      cases.forEach((line, expected) {
        final r = a.parse(line);
        expect((r?.street, r?.buildingNumber), expected, reason: line);
      });
    });

    test('keeps the original casing of the street', () {
      expect(a.parse('  RUA DO MODELO 5  ')?.street, 'RUA DO MODELO');
    });

    test('numbers that belong to the street name are not door numbers', () {
      final r = a.parse('Avenida 5 de Outubro, 12');
      expect((r?.street, r?.buildingNumber), ('Avenida 5 de Outubro', '12'));
    });

    test('floor info after the door number is left in the remainder', () {
      final r = a.parse('Rua Exemplo 100 3º Esq');
      expect(r?.buildingNumber, '100');
      expect(r?.remainder, '3º Esq');
    });

    test('entrance is split out of the remainder', () {
      final r = a.parse('Rua Exemplo 10, Entrada A, 2 Dto');
      expect(r?.entrance, 'Entrada A');
      expect(r?.remainder, contains('2 Dto'));
      expect(a.parse('Rua Exemplo 10 Ent. 2')?.entrance, 'Entrada 2');
      expect(a.parse('Rua Exemplo 10 Bloco B')?.entrance, 'Bloco B');
    });

    test('a street with no door number yields a null number', () {
      expect(
        a.parse('Rua Exemplo s/n'),
        const StreetAddress(street: 'Rua Exemplo'),
      );
      expect(a.parse('Rua Exemplo 3º Esq')?.buildingNumber, isNull);
    });

    test('lines that do not start with a street type are not streets', () {
      expect(a.parse('Ana Exemplo'), isNull);
      expect(a.parse('1000-001 Lisboa'), isNull);
      expect(a.parse('Ruana Teste 4'), isNull);
    });
  });

  group('entrance', () {
    test('ignores words that merely start like an abbreviation', () {
      expect(a.entrance('Entre portas'), isNull);
    });
  });
}
