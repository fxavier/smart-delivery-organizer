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

  test('different numbers, postal codes or entrances stay apart', () {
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
}
