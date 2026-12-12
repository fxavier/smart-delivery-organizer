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
}
