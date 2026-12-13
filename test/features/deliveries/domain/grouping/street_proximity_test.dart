import 'package:flutter_test/flutter_test.dart';
import 'package:smart_delivery_organizer/features/deliveries/domain/geo/street_positions.dart';
import 'package:smart_delivery_organizer/features/deliveries/domain/grouping/delivery_group.dart';
import 'package:smart_delivery_organizer/features/deliveries/domain/grouping/delivery_grouping_service.dart';

import 'delivery_grouping_service_test.dart' show parcel;

// Synthetic positions in Coimbra, roughly 100–1000 m apart:
//   Rua Norte (north) … Rua Perto (200 m south of it) … Rua Sul (1 km south)
final positions = StreetPositions.parse(
  streetsTsv: '''municipality\tstreet\tlat\tlon
Coimbra\tRua Norte\t40.21000\t-8.43000
Coimbra\tRua Sul\t40.20000\t-8.43000
Coimbra\tRua Perto\t40.20820\t-8.43000
Coimbra\tRua Meio\t40.20400\t-8.43000
''',
  placesTsv: 'place\tmunicipality\nCoimbra\tCoimbra\n',
);

void main() {
  final service = DeliveryGroupingService(positions: positions);

  List<String> streets(List<AreaGroup> areas) => [
    for (final s in areas.single.streets) s.label,
  ];

  test('streets are ordered by proximity, starting in the north', () {
    final input = [
      parcel('1', buildingId: 'a', street: 'Rua Sul'),
      parcel('2', buildingId: 'b', street: 'Rua Norte'),
      parcel('3', buildingId: 'c', street: 'Rua Meio'),
      parcel('4', buildingId: 'd', street: 'Rua Perto'),
    ];
    expect(streets(service.groupByArea(input)), [
      'Rua Norte',
      'Rua Perto',
      'Rua Meio',
      'Rua Sul',
    ]);
  });

  test('streets without a position follow, alphabetically', () {
    final areas = service.groupByArea([
      parcel('1', buildingId: 'a', street: 'Rua Zeta'),
      parcel('2', buildingId: 'b', street: 'Rua Sul'),
      parcel('3', buildingId: 'c', street: 'Rua Alfa'),
      parcel('4', buildingId: 'd', street: 'Rua Norte'),
    ]);
    expect(streets(areas), ['Rua Norte', 'Rua Sul', 'Rua Alfa', 'Rua Zeta']);
  });

  test('the order does not depend on input order', () {
    final input = [
      parcel('1', buildingId: 'a', street: 'Rua Sul'),
      parcel('2', buildingId: 'b', street: 'Rua Norte'),
      parcel('3', buildingId: 'c', street: 'Rua Zeta'),
      parcel('4', buildingId: 'd', street: 'Rua Perto'),
    ];
    expect(
      service.groupByArea(input.reversed.toList()),
      service.groupByArea(input),
    );
  });

  test('a locality outside the tables keeps the alphabetical order', () {
    final areas = service.groupByArea([
      parcel('1', buildingId: 'a', street: 'Rua Sul', city: 'Porto'),
      parcel('2', buildingId: 'b', street: 'Rua Norte', city: 'Porto'),
    ]);
    expect(streets(areas), ['Rua Norte', 'Rua Sul']);
  });

  test('"Sem bairro" streets are never located: they may mix localities '
      '(review 4)', () {
    final areas = service.groupByArea([
      parcel('1', buildingId: 'a', street: 'Rua Sul', postal: ''),
      parcel('2', buildingId: 'b', street: 'Rua Norte', postal: ''),
      parcel('3', buildingId: 'c', street: 'Rua Alfa', postal: ''),
    ]);
    expect(areas.single.kind, AreaKind.unknown);
    expect(streets(areas), ['Rua Alfa', 'Rua Norte', 'Rua Sul']);
  });

  test('without positions the order stays alphabetical', () {
    final areas = const DeliveryGroupingService().groupByArea([
      parcel('1', buildingId: 'a', street: 'Rua Sul'),
      parcel('2', buildingId: 'b', street: 'Rua Norte'),
      parcel('3', buildingId: 'c', street: 'Rua Meio'),
    ]);
    expect(streets(areas), ['Rua Meio', 'Rua Norte', 'Rua Sul']);
  });
}
