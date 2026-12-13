import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_delivery_organizer/features/deliveries/domain/geo/street_positions.dart';

const streets = '''municipality\tstreet\tlat\tlon
Coimbra\tRua da Sofia\t40.21334\t-8.43099
Coimbra\tRua de Aveiro\t40.21500\t-8.42000
Lousã\tRua de Aveiro\t40.11000\t-8.25000
Coimbra\tRua do Brasil\t40.20000\t-8.41000
Coimbra\tRua Brasil\t40.30000\t-8.41000
Coimbra\tLargo da Portagem\t40.20900\t-8.43000
Coimbra\tLargo Portagem\t40.20910\t-8.43010
Coimbra\tRua Partida\tnot-a-number\t-8.4

''';
const places = '''place\tmunicipality
Coimbra\tCoimbra
Lousã\tLousã
Souselas\tCoimbra
Covêlo\tCoimbra
Covelo\tLousã
Torres\tCoimbra
TORRES\tCoimbra
''';

void main() {
  final positions = StreetPositions.parse(
    streetsTsv: streets,
    placesTsv: places,
  );

  group('locate', () {
    test('finds a street in a municipality named on the label', () {
      final p = positions.locate('Rua da Sofia', 'Coimbra')!;
      expect((p.lat, p.lon), (40.21334, -8.43099));
    });

    test(
      'matches label spellings: abbreviations, particles, case, accents',
      () {
        expect(positions.locate('R. Sofia', 'COIMBRA'), isNotNull);
        expect(positions.locate('rua da sofia', 'coimbra'), isNotNull);
        expect(positions.locate('Rua de Aveiro', 'LOUSA')?.lat, 40.11);
      },
    );

    test('a postal locality maps to its municipality', () {
      expect(positions.locate('Rua da Sofia', 'Souselas')?.lat, 40.21334);
    });

    test('the same street name in another municipality is another street', () {
      expect(positions.locate('Rua de Aveiro', 'Coimbra')?.lat, 40.215);
      expect(positions.locate('Rua de Aveiro', 'Lousã')?.lat, 40.11);
    });

    test('unknown street or locality → null, never a guess', () {
      expect(positions.locate('Rua Inexistente', 'Coimbra'), isNull);
      expect(positions.locate('Rua da Sofia', 'Lisboa'), isNull);
      expect(positions.locate('', ''), isNull);
    });

    test('localities equal after normalisation in two municipalities → null '
        '(review 3)', () {
      // 'Rua de Aveiro' exists in both municipalities: any pick is a guess.
      expect(positions.locate('Rua de Aveiro', 'Covelo'), isNull);
      expect(positions.locate('Rua de Aveiro', 'Covêlo'), isNull);
    });

    test('the same locality written twice for one municipality is kept', () {
      expect(positions.locate('Rua da Sofia', 'Torres'), isNotNull);
    });

    test('names equal after normalisation but far apart → null', () {
      // 'Rua do Brasil' and 'Rua Brasil' are 11 km apart.
      expect(positions.locate('Rua do Brasil', 'Coimbra'), isNull);
    });

    test('names equal after normalisation and close together → kept', () {
      expect(positions.locate('Largo da Portagem', 'Coimbra'), isNotNull);
    });

    test('malformed rows are skipped', () {
      expect(positions.locate('Rua Partida', 'Coimbra'), isNull);
      expect(positions.length, 4); // Sofia, Aveiro ×2, Portagem; Brasil is null
    });

    test('the empty table locates nothing', () {
      expect(StreetPositions.empty.locate('Rua da Sofia', 'Coimbra'), isNull);
    });
  });

  test('metresTo: 0.001° of latitude is about 111 m', () {
    const a = GeoPoint(40.2, -8.4);
    const b = GeoPoint(40.201, -8.4);
    expect(a.metresTo(b), closeTo(111, 1));
    expect(a.metresTo(a), 0);
  });

  test('the bundled Coimbra tables load and locate known streets', () {
    final real = StreetPositions.parse(
      streetsTsv: File('assets/geo/coimbra_streets.tsv').readAsStringSync(),
      placesTsv: File('assets/geo/coimbra_places.tsv').readAsStringSync(),
    );
    expect(real.length, greaterThan(7000));
    final sofia = real.locate('Rua da Sofia', 'Coimbra')!;
    expect(sofia.lat, closeTo(40.2133, 0.001));
    expect(sofia.lon, closeTo(-8.431, 0.001));
    expect(real.locate('Rua da Sofia', 'Souselas'), isNotNull);
  });
}
