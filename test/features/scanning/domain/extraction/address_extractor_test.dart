import 'package:flutter_test/flutter_test.dart';
import 'package:smart_delivery_organizer/core/utils/address_normalizer.dart';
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

    test('a lone letter right after the door number is part of it', () {
      expect(a.parse('Rua Teste 100 A')?.buildingNumber, '100A');
      final r = a.parse('Rua Teste 100 A, 2º Esq');
      expect((r?.buildingNumber, r?.remainder), ('100A', '2º Esq'));
      expect(r?.ambiguousNumber, isFalse);
    });

    test('a door number that may be a floor is flagged ambiguous', () {
      final r = a.parse('Rua Teste 2 Dto');
      expect((r?.buildingNumber, r?.ambiguousNumber), ('2', true));
      expect(a.parse('Rua Teste 5 Esquerdo')?.ambiguousNumber, isTrue);
    });

    test('a letter between two numbers is not a door suffix', () {
      for (final line in ['Rua Teste 10 e 12', 'Rua Teste 10 a 14']) {
        final r = a.parse(line);
        expect(
          (r?.buildingNumber, r?.ambiguousNumber),
          ('10', true),
          reason: line,
        );
      }
    });

    test('unexplained numbers or letters after the door are flagged', () {
      expect(a.parse('Rua Teste 10 3 A')?.ambiguousNumber, isTrue);
      expect(a.parse('Rua Teste 10, 2')?.ambiguousNumber, isTrue);
      expect(a.parse('Rua Teste 100 A 2 Dto')?.ambiguousNumber, isTrue);
      expect(a.parse('Rua Teste 100 3º B')?.ambiguousNumber, isFalse);
    });

    test('recognised floor text after the door is not ambiguous', () {
      for (final line in [
        'Rua Teste 100 2 Dto',
        'Rua Teste 100 3º Esq',
        'Rua Teste 100 R/C',
        'Rua Teste 100',
        'Rua Teste 12-14 1 andar',
      ]) {
        expect(a.parse(line)?.ambiguousNumber, isFalse, reason: line);
      }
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

    test('every AddressNormalizer street type is a street line', () {
      // Mirrors AddressNormalizer._streetTypes (private); the expansion check
      // below fails if an entry here drifts from the normaliser.
      const types = {
        'R': 'RUA',
        'AV': 'AVENIDA',
        'AVE': 'AVENIDA',
        'AVN': 'AVENIDA',
        'AVDA': 'AVENIDA',
        'TV': 'TRAVESSA',
        'TRV': 'TRAVESSA',
        'TRAV': 'TRAVESSA',
        'LG': 'LARGO',
        'LGO': 'LARGO',
        'PC': 'PRACA',
        'PCA': 'PRACA',
        'PR': 'PRACA',
        'EST': 'ESTRADA',
        'ESTR': 'ESTRADA',
        'AL': 'ALAMEDA',
        'ALAM': 'ALAMEDA',
        'BC': 'BECO',
        'BCO': 'BECO',
        'CALC': 'CALCADA',
        'CC': 'CALCADA',
        'URB': 'URBANIZACAO',
        'QTA': 'QUINTA',
        'ROT': 'ROTUNDA',
      };
      const n = AddressNormalizer();
      final words = {
        ...types.values,
        'Praça',
        'Calçada',
        'Urbanização',
        'Quinta',
        'Rotunda',
      };
      types.forEach((abbr, word) {
        expect(n.street('$abbr Teste 1').split(' ').first, word, reason: abbr);
        for (final form in ['$abbr Teste 1', '$abbr. Teste 1']) {
          expect(a.parse(form)?.buildingNumber, '1', reason: form);
        }
      });
      for (final w in words) {
        expect(a.isStreetLine('$w Teste 1'), isTrue, reason: w);
      }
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

  group('find', () {
    test('takes the street line closest above the postal line', () {
      final lines = ['Ana Exemplo', 'Rua Teste 1', '2º Esq', '1000-001 Lisboa'];
      final r = a.find(lines, postalLine: 3);
      expect(
        (r?.address.street, r?.line, r?.ambiguous),
        ('Rua Teste', 1, false),
      );
    });

    test('does not cross a marker or another address', () {
      final lines = [
        'Av. Remetente 9',
        '4000-123 Porto',
        'Para: Ana Exemplo',
        '1000-001 Lisboa',
      ];
      expect(a.find(lines, postalLine: 3), isNull);
    });

    test('a street far above the postal line is not taken', () {
      final lines = ['Rua Teste 1', 'a', 'b', 'c', 'd', '1000-001 Lisboa'];
      expect(a.find(lines, postalLine: 5), isNull);
    });

    test('without a postal line prefers the recipient section', () {
      final lines = [
        'Destinatário: Ana Exemplo',
        'Rua Teste 1',
        'Remetente: Loja Fictícia',
        'Av. Modelo 50',
      ];
      final r = a.find(lines);
      expect((r?.address.street, r?.ambiguous), ('Rua Teste', false));
    });

    test(
      'without a postal line or markers: last street, ambiguous if several',
      () {
        final r = a.find(['Av. Modelo 50', 'Ana Exemplo', 'Rua Teste 1']);
        expect((r?.address.street, r?.ambiguous), ('Rua Teste', true));
        expect(a.find(['Ana Exemplo', 'Rua Teste 1'])?.ambiguous, isFalse);
        expect(a.find(['Ana Exemplo']), isNull);
      },
    );
  });

  group('neighbourhood', () {
    test('reads a bairro line in display form', () {
      expect(a.neighbourhood('Bairro da Boavista'), 'Bairro da Boavista');
    });

    test('expands the Bº and B.º abbreviations', () {
      expect(a.neighbourhood('Bº Alto'), 'Bairro Alto');
      expect(a.neighbourhood('B.º do Rego'), 'Bairro do Rego');
    });

    test('drops lot and door details', () {
      expect(
        a.neighbourhood('Bairro da Boavista, Lote 5'),
        'Bairro da Boavista',
      );
      expect(a.neighbourhood('Bairro Novo 12'), 'Bairro Novo');
      expect(a.neighbourhood('Bairro Novo Lote 3 2º Dto'), 'Bairro Novo');
    });

    test('finds a bairro after the street', () {
      expect(a.neighbourhood('Rua A 10, Bairro Azul'), 'Bairro Azul');
    });

    test('keeps names starting with N, Lt or Nr (review B2)', () {
      expect(
        a.neighbourhood('Bairro de Nossa Senhora'),
        'Bairro de Nossa Senhora',
      );
      expect(a.neighbourhood('Bairro do Norte'), 'Bairro do Norte');
      expect(a.neighbourhood('Bairro Santo Nome'), 'Bairro Santo Nome');
      expect(a.neighbourhood('Bairro Alto Novo'), 'Bairro Alto Novo');
      expect(a.neighbourhood('Bairro Ltda Velha'), 'Bairro Ltda Velha');
      expect(a.neighbourhood('Bairro Nrb'), 'Bairro Nrb');
      expect(a.neighbourhood('Bairro Norte n.º 3'), 'Bairro Norte');
      expect(a.neighbourhood('Bairro Norte Lt. 3'), 'Bairro Norte');
      expect(a.neighbourhood('Bairro Norte nr 3'), 'Bairro Norte');
    });

    test('bairros named after a date are read (review 2)', () {
      expect(a.neighbourhood('Bairro 25 de Abril'), 'Bairro 25 de Abril');
      expect(a.neighbourhood('Bairro 1º de Maio, Lote 3'), 'Bairro 1º de Maio');
    });

    test('Bº followed by a number is not a bairro (review M2)', () {
      expect(a.neighbourhood('Rua A, Bº 3'), isNull);
      expect(a.isNeighbourhoodLine('Bº 3'), isFalse);
    });

    test('ignores lines without a bairro', () {
      expect(a.neighbourhood('Rua do Bairro 10'), isNull);
      expect(a.neighbourhood('Bairro'), isNull);
      expect(a.neighbourhood('Ana Bairro Silva'), isNull);
    });

    test('floor after an inline bairro is kept (review M1)', () {
      final s = a.parse('Rua A 5, Bairro Y 2º Esq')!;
      expect((s.street, s.buildingNumber), ('Rua A', '5'));
      expect(s.remainder, '2º Esq');
    });

    test('a bairro after the street is not read as door or floor', () {
      final s = a.parse('Rua A 10 2º Esq, Bairro B')!;
      expect((s.street, s.buildingNumber), ('Rua A', '10'));
      expect(s.remainder, '2º Esq');
      expect(s.ambiguousNumber, isFalse);
    });
  });
}
