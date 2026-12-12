import 'package:flutter_test/flutter_test.dart';
import 'package:smart_delivery_organizer/features/scanning/domain/extraction/floor_extractor.dart';

void main() {
  const f = FloorExtractor();

  FloorInfo x(String s) => f.extract(s);

  group('floor', () {
    test('R/C is the ground floor', () {
      expect(x('R/C').floor, 'RC');
    });

    test('ground floor spellings map to RC', () {
      for (final s in ['RC', 'r/c', 'R / C', 'Rés-do-chão', 'res do chao']) {
        expect(x(s).floor, 'RC', reason: s);
      }
    });

    test('cave and sub-level caves', () {
      expect(x('Cave').floor, 'CAVE');
      expect(x('1.ª Cave').floor, 'CAVE');
      expect(x('2.ª Cave').floor, 'CAVE2');
      expect(x('3ª cave').floor, 'CAVE3');
    });

    test('negative floors are caves, never positive floors', () {
      expect(x('Piso -1').floor, 'CAVE');
      expect(x('piso - 2').floor, 'CAVE2');
      expect(x('Rua Teste 10 Piso -1').floor, 'CAVE');
      expect(x('Piso -10').floor, 'CAVE10');
    });

    test('loja and sobreloja are distinct', () {
      expect(x('Loja').floor, 'LOJA');
      expect(x('Sobreloja').floor, 'SOBRELOJA');
    });

    test('numbered floors in their common spellings', () {
      expect(x('1.º andar').floor, '1');
      expect(x('1º').floor, '1');
      expect(x('1 andar').floor, '1');
      expect(x('3º Esq').floor, '3');
      expect(x('2 Dto').floor, '2');
      expect(x('Piso 4').floor, '4');
      expect(x('10.º').floor, '10');
    });

    test('a bare number with no floor marker is not a floor', () {
      expect(x('100').floor, isNull);
      expect(x('Lisboa').floor, isNull);
      expect(x('').floor, isNull);
    });
  });

  group('apartment', () {
    test('sides map to canonical ids', () {
      expect(x('3º Esq').apartment, 'ESQ');
      expect(x('3º Esq.').apartment, 'ESQ');
      expect(x('1 Esquerdo').apartment, 'ESQ');
      expect(x('2 Dto').apartment, 'DTO');
      expect(x('2.º Direito').apartment, 'DTO');
      expect(x('R/C Frente').apartment, 'FRENTE');
      expect(x('1º Frt').apartment, 'FRENTE');
      expect(x('4º Trás').apartment, 'TRAS');
      expect(x('4 Tras').apartment, 'TRAS');
    });

    test('literal door ids are kept uppercased', () {
      expect(x('Fração B'), const FloorInfo(apartment: 'B'));
      expect(x('apt 3B'), const FloorInfo(apartment: '3B'));
      expect(x('3º B'), const FloorInfo(floor: '3', apartment: 'B'));
    });

    test('floor and side together', () {
      expect(x('R/C Esq'), const FloorInfo(floor: 'RC', apartment: 'ESQ'));
      expect(
        x('2.ª Cave Dto'),
        const FloorInfo(floor: 'CAVE2', apartment: 'DTO'),
      );
    });

    test('nothing recognised yields an empty result, never a guess', () {
      expect(x('Lisboa').isEmpty, isTrue);
    });
  });

  group('canonicalise (courier-typed floor)', () {
    FloorInfo c(String s) => f.canonicalise(s);

    test('unrecognised floor text is never lost', () {
      expect(
        c('Mezanino Esq'),
        const FloorInfo(floor: 'MEZANINO ESQ', apartment: 'ESQ'),
      );
      expect(c('Sótão'), const FloorInfo(floor: 'SOTAO'));
    });

    test('floor 0 is the ground floor', () {
      expect(f.extract('Piso 0').floor, 'RC');
      expect(c('Piso 0'), const FloorInfo(floor: 'RC'));
    });

    test('label spellings canonicalise as in extraction', () {
      expect(c('R/C'), const FloorInfo(floor: 'RC'));
      expect(c('1º'), const FloorInfo(floor: '1'));
      expect(c('Cave'), const FloorInfo(floor: 'CAVE'));
      expect(c('2 Esq'), const FloorInfo(floor: '2', apartment: 'ESQ'));
      expect(c('Esq'), const FloorInfo(apartment: 'ESQ'));
    });

    test('a bare typed number is a floor; negative is a cave', () {
      expect(c(' 3 '), const FloorInfo(floor: '3'));
      expect(c('03'), const FloorInfo(floor: '3'));
      expect(c('0'), const FloorInfo(floor: 'RC'));
      expect(c('-1'), const FloorInfo(floor: 'CAVE'));
      expect(c('-2'), const FloorInfo(floor: 'CAVE2'));
    });

    test('unrecognised text is kept uppercased; blank is unknown', () {
      expect(c('Mezanino'), const FloorInfo(floor: 'MEZANINO'));
      expect(c('   '), const FloorInfo());
    });
  });
}
