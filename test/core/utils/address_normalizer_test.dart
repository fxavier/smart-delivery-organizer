import 'package:flutter_test/flutter_test.dart';
import 'package:smart_delivery_organizer/core/utils/address_normalizer.dart';

void main() {
  const n = AddressNormalizer();

  group('street', () {
    test('equivalent spellings of the same street normalise equally', () {
      final a = n.street('Rua da Sofia, n.º 100');
      expect(n.street('R. da Sofia 100'), a);
      expect(n.street('Rua Sofia, 100'), a);
      expect(n.street('RUA DA SOFIA'), a);
      expect(a, 'RUA SOFIA');
    });

    test('removes diacritics and expands abbreviations', () {
      expect(n.street('Pç. da República'), 'PRACA REPUBLICA');
      expect(n.street('Av. João XXI'), 'AVENIDA JOAO XXI');
      expect(n.street('Tv. do Carmo'), 'TRAVESSA CARMO');
      expect(n.street('Lg. Camões'), 'LARGO CAMOES');
      expect(n.street('Estr. de Benfica'), 'ESTRADA BENFICA');
      expect(n.street('Al. dos Oceanos'), 'ALAMEDA OCEANOS');
      expect(n.street('Bc. das Flores'), 'BECO FLORES');
    });

    test('different streets stay different', () {
      expect(n.street('Rua da Sofia'), isNot(n.street('Avenida da Sofia')));
      expect(n.street('Rua 5 de Outubro'), 'RUA 5 OUTUBRO');
    });
  });

  group('building number', () {
    test('keeps suffixes and drops separators', () {
      expect(n.buildingNumber('100'), '100');
      expect(n.buildingNumber('100 A'), '100A');
      expect(n.buildingNumber('100-a'), '100A');
      expect(n.buildingNumber('n.º 100'), '100');
      expect(n.buildingNumber('100'), isNot(n.buildingNumber('100A')));
    });

    test('no number yields null', () {
      expect(n.buildingNumber('s/n'), isNull);
      expect(n.buildingNumber('  '), isNull);
    });
  });

  group('postal code', () {
    test('normalises to NNNN-NNN', () {
      expect(n.postalCode('3000-123'), '3000-123');
      expect(n.postalCode('3000 123'), '3000-123');
      expect(n.postalCode('3000123'), '3000-123');
      expect(n.postalCode('3000–123'), '3000-123');
    });

    test('invalid codes yield null', () {
      expect(n.postalCode('300-123'), isNull);
      expect(n.postalCode('0000-123'), isNull);
      expect(n.postalCode('abc'), isNull);
    });
  });

  test('city', () {
    expect(n.city(' coimbra '), 'COIMBRA');
    expect(n.city('Vila Nova de Gaia'), 'VILA NOVA DE GAIA');
    expect(n.city('Póvoa de Varzim'), 'POVOA DE VARZIM');
  });
}
