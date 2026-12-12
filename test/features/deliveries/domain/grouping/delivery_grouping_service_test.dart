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
}
