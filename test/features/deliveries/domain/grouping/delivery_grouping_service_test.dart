import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_delivery_organizer/features/deliveries/domain/grouping/delivery_grouping_service.dart';
import 'package:smart_delivery_organizer/features/parcels/domain/parcel.dart';

Parcel parcel(
  String id, {
  String? buildingId = 'b-sofia-100',
  String street = 'Rua da Sofia',
  String number = '100',
  String postal = '3000-123',
  String city = 'Coimbra',
  String? entrance,
  String? neighbourhood,
  String? floor,
  String? apartment,
  String name = 'Ana Silva',
  DateTime? scannedAt,
  bool requiresReview = false,
}) => Parcel(
  id: id,
  recipientName: name,
  street: street,
  buildingNumber: number,
  postalCode: postal,
  city: city,
  entrance: entrance,
  neighbourhood: neighbourhood,
  floor: floor,
  apartment: apartment,
  status: ParcelStatus.pending,
  scannedAt: scannedAt ?? DateTime(2026, 12, 12, 9),
  requiresReview: requiresReview,
  batchId: 'batch-1',
  buildingId: buildingId,
);

void main() {
  const service = DeliveryGroupingService();

  List<String> ids(Iterable<Parcel> ps) => ps.map((p) => p.id).toList();

  test('empty input → no groups', () {
    expect(service.group(const []), isEmpty);
  });

  test('parcels sharing a buildingId form one building group', () {
    final groups = service.group([parcel('p1'), parcel('p2')]);

    expect(groups, hasLength(1));
    expect(groups.single.key, 'b-sofia-100');
    expect(groups.single.buildingId, 'b-sofia-100');
    expect(groups.single.parcelCount, 2);
  });

  test('parcels without buildingId are never merged', () {
    final groups = service.group([
      parcel('p1', buildingId: null),
      parcel('p2', buildingId: null),
    ]);

    expect(
      groups.map((g) => g.key),
      unorderedEquals(['parcel:p1', 'parcel:p2']),
    );
    expect(groups.every((g) => g.buildingId == null), isTrue);
    expect(groups.every((g) => g.parcelCount == 1), isTrue);
  });

  test('distinct buildingIds are never merged, even on the same street', () {
    final groups = service.group([
      parcel('p1', buildingId: 'b-100'),
      parcel('p2', buildingId: 'b-100A', number: '100A'),
      parcel('p3', buildingId: 'b-100-cp', postal: '3000-124'),
      parcel('p4', buildingId: 'b-100-ea', entrance: 'A'),
    ]);

    expect(groups, hasLength(4));
  });

  test('a shared buildingId is trusted even if addresses differ '
      '(manual reassignment wins)', () {
    final groups = service.group([
      parcel('p1', buildingId: 'b-x', number: '100'),
      parcel('p2', buildingId: 'b-x', number: '102'),
    ]);

    expect(groups, hasLength(1));
    expect(groups.single.parcelCount, 2);
  });

  group('addressLabel', () {
    test('omits blank parts without dangling separators', () {
      String label(Parcel p) => service.group([p]).single.addressLabel;

      expect(
        label(parcel('p1', buildingId: null, number: ' ')),
        'Rua da Sofia — 3000-123 Coimbra',
      );
      expect(
        label(parcel('p2', buildingId: null, postal: '', city: ' ')),
        'Rua da Sofia, 100',
      );
      expect(
        label(parcel('p3', buildingId: null, postal: '')),
        'Rua da Sofia, 100 — Coimbra',
      );
    });

    test('street, number — postal code city', () {
      final g = service.group([parcel('p1')]).single;
      expect(g.addressLabel, 'Rua da Sofia, 100 — 3000-123 Coimbra');
    });

    test('includes the entrance when known', () {
      final g = service.group([parcel('p1', entrance: 'B')]).single;
      expect(g.addressLabel, 'Rua da Sofia, 100, Entrada B — 3000-123 Coimbra');
    });

    test('does not repeat "Entrada" or show a blank entrance', () {
      final a = service.group([parcel('p1', entrance: 'Entrada C')]).single;
      final b = service.group([parcel('p2', entrance: '  ')]).single;
      expect(a.addressLabel, 'Rua da Sofia, 100, Entrada C — 3000-123 Coimbra');
      expect(b.addressLabel, 'Rua da Sofia, 100 — 3000-123 Coimbra');
    });

    test('is taken from the first parcel in stable order, '
        'whatever the input order', () {
      final a = parcel('a', floor: '1', street: 'R. da Sofia');
      final b = parcel('b', floor: 'RC', street: 'Rua da Sofia');
      expect(
        service.group([a, b]).single.addressLabel,
        service.group([b, a]).single.addressLabel,
      );
      expect(
        service.group([a, b]).single.addressLabel,
        startsWith('Rua da Sofia,'),
      );
    });
  });

  group('floors', () {
    test('Rua da Sofia 100: R/C (2), 1.º Andar (2), 2.º Andar (1), '
        'Piso desconhecido (1)', () {
      final groups = service.group([
        parcel('u1'),
        parcel('f2', floor: '2', apartment: 'ESQ'),
        parcel('f1a', floor: '1', apartment: 'DTO'),
        parcel('rc1', floor: 'RC', apartment: 'ESQ'),
        parcel('f1b', floor: '1', apartment: 'ESQ'),
        parcel('rc2', floor: 'RC', apartment: 'DTO'),
      ]);

      final floors = groups.single.floors;
      expect(floors.map((f) => f.label), [
        'R/C',
        '1.º Andar',
        '2.º Andar',
        'Piso desconhecido',
      ]);
      expect(floors.map((f) => f.parcels.length), [2, 2, 1, 1]);
      expect(floors.last.floor, isNull);
      expect(groups.single.parcelCount, 6);
    });

    test('ordered by floorRank: caves, R/C, loja, sobreloja, numbered, '
        'unrecognised, unknown', () {
      final floors =
          service
              .group([
                for (final f in [
                  '10',
                  null,
                  'MEZZ',
                  '2',
                  'SOBRELOJA',
                  'LOJA',
                  'RC',
                  'CAVE',
                  'CAVE2',
                ])
                  parcel('p$f', floor: f),
              ])
              .single
              .floors;

      expect(floors.map((f) => f.floor), [
        'CAVE2',
        'CAVE',
        'RC',
        'LOJA',
        'SOBRELOJA',
        '2',
        '10',
        'MEZZ',
        null,
      ]);
    });

    test('same floor, different apartments → one floor group', () {
      final floors =
          service
              .group([
                parcel('a', floor: '3', apartment: 'ESQ'),
                parcel('b', floor: '3', apartment: 'DTO'),
                parcel('c', floor: '3', apartment: 'FRENTE'),
              ])
              .single
              .floors;

      expect(floors, hasLength(1));
      expect(floors.single.parcels, hasLength(3));
    });
  });

  group('parcels within a floor', () {
    test('by apartment in natural order, missing apartment last', () {
      final floor =
          service
              .group([
                parcel('none', floor: '1'),
                parcel('10', floor: '1', apartment: '10'),
                parcel('b', floor: '1', apartment: 'B'),
                parcel('2', floor: '1', apartment: '2'),
                parcel('a', floor: '1', apartment: 'a'),
              ])
              .single
              .floors
              .single;

      expect(ids(floor.parcels), ['2', '10', 'a', 'b', 'none']);
    });

    test('then recipient name ignoring case and diacritics, '
        'then scannedAt, then id', () {
      final t0 = DateTime(2026, 12, 12, 9);
      final t1 = t0.add(const Duration(minutes: 1));
      final floor =
          service
              .group([
                parcel('z', floor: '1', name: 'bruno'),
                parcel('y', floor: '1', name: 'Álvaro', scannedAt: t0),
                parcel('x', floor: '1', name: 'alvaro', scannedAt: t1),
                parcel('w', floor: '1', name: 'ALVARO', scannedAt: t1),
              ])
              .single
              .floors
              .single;

      expect(ids(floor.parcels), ['y', 'w', 'x', 'z']);
    });
  });

  group('building order', () {
    test('by normalised street, then numeric building number with suffix, '
        'then postal code', () {
      final groups = service.group([
        parcel(
          'p1',
          buildingId: 'sofia-102',
          street: 'R. Sofia',
          number: '102',
        ),
        parcel('p2', buildingId: 'sofia-100A', number: '100A'),
        parcel('p3', buildingId: 'sofia-100-124', postal: '3000-124'),
        parcel('p4', buildingId: 'sofia-100'),
        parcel('p5', buildingId: 'sofia-20', number: '20'),
        parcel(
          'p6',
          buildingId: 'av-5',
          street: 'Avenida Fernão de Magalhães',
          number: '5',
        ),
        parcel('p7', buildingId: 'sofia-9', street: 'rua sofia', number: '9'),
      ]);

      expect(groups.map((g) => g.key), [
        'av-5',
        'sofia-9',
        'sofia-20',
        'sofia-100',
        'sofia-100-124',
        'sofia-100A',
        'sofia-102',
      ]);
    });

    test('unmatched parcels are placed by address like any building', () {
      final groups = service.group([
        parcel('z', buildingId: null, street: 'Rua Zeca Afonso', number: '1'),
        parcel('m', buildingId: 'sofia-100'),
        parcel(
          'a',
          buildingId: null,
          street: 'Avenida Sá da Bandeira',
          number: 's/n',
        ),
      ]);

      expect(groups.map((g) => g.key), ['parcel:a', 'sofia-100', 'parcel:z']);
    });

    test('output is identical whatever the input order', () {
      final input = _batch(60);
      final expected = service.group(input);
      final rnd = Random(42);
      for (var i = 0; i < 5; i++) {
        expect(service.group([...input]..shuffle(rnd)), expected);
      }
    });
  });

  test('requiresReview parcels stay identifiable on their building', () {
    final groups = service.group([
      parcel('ok', buildingId: 'a', street: 'Rua A'),
      parcel('rev', buildingId: 'b', street: 'Rua B', requiresReview: true),
    ]);

    expect(groups.map((g) => g.hasReview), [false, true]);
    expect(groups.last.floors.single.parcels.single.requiresReview, isTrue);
  });

  test('600 parcels: every parcel grouped once, correctly, quickly', () {
    final input = _batch(600)..shuffle(Random(7));
    final sw = Stopwatch()..start();
    final groups = service.group(input);
    sw.stop();

    final out = [
      for (final b in groups)
        for (final f in b.floors) ...f.parcels,
    ];
    expect(ids(out)..sort(), ids(input)..sort());
    for (final b in groups) {
      for (final f in b.floors) {
        expect(f.parcels.every((p) => p.floor == f.floor), isTrue);
        expect(
          f.parcels.every((p) => (p.buildingId ?? 'parcel:${p.id}') == b.key),
          isTrue,
        );
      }
    }
    // 45 matched buildings (b0, b10… are only ever unmatched) + 60 unmatched.
    expect(groups, hasLength(105));
    expect(
      sw.elapsedMilliseconds,
      lessThan(2000),
    ); // generous: guards O(n²), not CI speed
  });
}

/// Deterministic synthetic batch: 50 buildings, mixed floors/apartments,
/// every 10th parcel unmatched.
List<Parcel> _batch(int n) {
  const floors = [null, 'RC', '1', '2', '3', 'CAVE', 'LOJA'];
  const apts = [null, 'ESQ', 'DTO', '2', '10', 'A'];
  return [
    for (var i = 0; i < n; i++)
      parcel(
        'p$i',
        buildingId: i % 10 == 0 ? null : 'b${i % 50}',
        street: 'Rua ${String.fromCharCode(65 + i % 26)}',
        number: '${i % 50}',
        floor: floors[i % floors.length],
        apartment: apts[i % apts.length],
        name: 'Nome ${i % 13}',
        scannedAt: DateTime(2026, 12, 12, 9).add(Duration(seconds: i % 17)),
      ),
  ];
}
