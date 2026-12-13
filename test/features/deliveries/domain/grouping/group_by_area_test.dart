import 'package:flutter_test/flutter_test.dart';
import 'package:smart_delivery_organizer/features/deliveries/domain/grouping/delivery_group.dart';
import 'package:smart_delivery_organizer/features/deliveries/domain/grouping/delivery_grouping_service.dart';

import 'delivery_grouping_service_test.dart' show parcel;

void main() {
  const service = DeliveryGroupingService();

  List<String> labels(List<AreaGroup> areas) => [
    for (final a in areas) a.label,
  ];
  List<String> streets(AreaGroup a) => [for (final s in a.streets) s.label];
  List<String> numbers(StreetGroup s) => [
    for (final b in s.buildings) b.floors.first.parcels.first.buildingNumber,
  ];

  test('empty input → no areas', () {
    expect(service.groupByArea(const []), isEmpty);
  });

  test('parcels of one bairro form one area, street by street', () {
    final areas = service.groupByArea([
      parcel(
        '1',
        buildingId: 'r10',
        street: 'Rua B',
        number: '10',
        neighbourhood: 'Bairro Azul',
      ),
      parcel(
        '2',
        buildingId: 'a5',
        street: 'Avenida A',
        number: '5',
        neighbourhood: 'Bairro Azul',
      ),
      parcel(
        '3',
        buildingId: 'r2',
        street: 'Rua B',
        number: '2',
        neighbourhood: 'Bairro Azul',
      ),
    ]);
    expect(labels(areas), ['Bairro Azul']);
    expect(areas.single.kind, AreaKind.neighbourhood);
    expect(streets(areas.single), ['Avenida A', 'Rua B']);
    expect(numbers(areas.single.streets[1]), ['2', '10']);
    expect(areas.single.parcelCount, 3);
    expect(areas.single.buildingCount, 3);
  });

  test('bairro spellings match: "Bairro Alto", "bº alto", "Alto"', () {
    final areas = service.groupByArea([
      parcel('1', buildingId: 'x', neighbourhood: 'Bairro Alto'),
      parcel('2', buildingId: 'y', number: '7', neighbourhood: 'bº alto'),
      parcel('3', buildingId: 'z', number: '9', neighbourhood: 'Alto'),
    ]);
    expect(areas, hasLength(1));
    expect(areas.single.label, 'Bairro Alto');
  });

  test('same bairro name in another city is another area', () {
    final areas = service.groupByArea([
      parcel('1', buildingId: 'x', neighbourhood: 'Bairro Novo'),
      parcel(
        '2',
        buildingId: 'y',
        city: 'Porto',
        postal: '4000-001',
        neighbourhood: 'Bairro Novo',
      ),
    ]);
    expect(areas, hasLength(2));
    expect({for (final a in areas) a.city}, {'Coimbra', 'Porto'});
  });

  test('without a bairro, parcels group by 4-digit postal zone', () {
    final areas = service.groupByArea([
      parcel('1', buildingId: 'x', postal: '3000-123'),
      parcel('2', buildingId: 'y', street: 'Rua Z', postal: '3000-999'),
      parcel('3', buildingId: 'z', postal: '3030-001'),
    ]);
    expect(labels(areas), ['Zona postal 3000', 'Zona postal 3030']);
    expect(areas.first.kind, AreaKind.postalZone);
    expect(streets(areas.first), ['Rua da Sofia', 'Rua Z']);
  });

  test('a parcel without bairro joins the bairro known for its street', () {
    final areas = service.groupByArea([
      parcel('1', buildingId: 'x', number: '1', neighbourhood: 'Bairro Azul'),
      parcel('2', buildingId: 'y', number: '3'),
    ]);
    expect(labels(areas), ['Bairro Azul']);
    expect(numbers(areas.single.streets.single), ['1', '3']);
  });

  test('conflicting bairros on a street are not inferred (review B1)', () {
    final input = [
      parcel('1', buildingId: 'a', number: '1', neighbourhood: 'Bairro X'),
      parcel('2', buildingId: 'b', number: '3', neighbourhood: 'Bairro Y'),
      parcel('3', buildingId: 'c', number: '5'),
    ];
    final areas = service.groupByArea(input);
    expect(labels(areas), ['Bairro X', 'Bairro Y', 'Zona postal 3000']);
    expect(service.groupByArea(input.reversed.toList()), areas);
  });

  test('spellings of one bairro on a street still infer it', () {
    final areas = service.groupByArea([
      parcel('1', buildingId: 'a', number: '1', neighbourhood: 'bº azul'),
      parcel('2', buildingId: 'b', number: '3', neighbourhood: 'Bairro Azul'),
      parcel('3', buildingId: 'c', number: '5'),
    ]);
    expect(labels(areas), ['Bairro Azul']);
    expect(areas.single.parcelCount, 3);
  });

  test('inference can use parcels outside the filtered list (review M3)', () {
    final known = parcel('1', buildingId: 'a', neighbourhood: 'Bairro Azul');
    final other = parcel('2', buildingId: 'b', number: '3');
    final areas = service.groupByArea([other], batch: [known, other]);
    expect(labels(areas), ['Bairro Azul']);
  });

  test('"Bairro da Boavista" and "Boavista" match (review M6)', () {
    final areas = service.groupByArea([
      parcel('1', buildingId: 'a', neighbourhood: 'Bairro da Boavista'),
      parcel('2', buildingId: 'b', street: 'Rua Z', neighbourhood: 'Boavista'),
    ]);
    expect(labels(areas), ['Bairro da Boavista']);
  });

  test('one street in two postal zones shows the zone (review M4)', () {
    final areas = service.groupByArea([
      parcel('1', buildingId: 'a', postal: '1100-001', neighbourhood: 'B Q'),
      parcel('2', buildingId: 'b', postal: '1170-001', neighbourhood: 'B Q'),
    ]);
    expect(streets(areas.single), [
      'Rua da Sofia · 1100',
      'Rua da Sofia · 1170',
    ]);
  });

  test('a street without postal code never shows "null" (review 2)', () {
    final areas = service.groupByArea([
      parcel('1', buildingId: 'a', postal: '1100-001', neighbourhood: 'B X'),
      parcel('2', buildingId: 'b', postal: '', neighbourhood: 'B X'),
    ]);
    expect(streets(areas.single), [
      'Rua da Sofia · 1100',
      'Rua da Sofia · sem código postal',
    ]);
  });

  test('streets sort by name, then zone (review 2)', () {
    final areas = service.groupByArea([
      parcel('1', buildingId: 'a', street: 'Rua A B'),
      parcel('2', buildingId: 'b', street: 'Rua A'),
    ]);
    expect(streets(areas.single), ['Rua A', 'Rua A B']);
  });

  test('the street bairro is not borrowed across postal zones', () {
    final areas = service.groupByArea([
      parcel('1', buildingId: 'x', neighbourhood: 'Bairro Azul'),
      parcel('2', buildingId: 'y', postal: '3030-001'),
    ]);
    expect(labels(areas), ['Bairro Azul', 'Zona postal 3030']);
  });

  test('a building is never split across areas', () {
    final areas = service.groupByArea([
      parcel('1', buildingId: 'same', floor: '1'),
      parcel('2', buildingId: 'same', floor: '2', neighbourhood: 'Bairro Azul'),
    ]);
    expect(labels(areas), ['Bairro Azul']);
    expect(areas.single.streets.single.buildings.single.parcelCount, 2);
  });

  test('no bairro and no valid postal code → "Sem bairro", listed last', () {
    final areas = service.groupByArea([
      parcel('1', buildingId: null, postal: '???'),
      parcel('2', buildingId: 'x', postal: '3000-123'),
      parcel(
        '3',
        buildingId: 'y',
        street: 'Rua Z',
        neighbourhood: 'Bairro Zeta',
      ),
    ]);
    expect(labels(areas), ['Bairro Zeta', 'Zona postal 3000', 'Sem bairro']);
    expect(areas.last.kind, AreaKind.unknown);
  });

  test('unmatched parcels stay separate inside their street', () {
    final areas = service.groupByArea([
      parcel('1', buildingId: null),
      parcel('2', buildingId: null),
    ]);
    expect(areas.single.streets.single.buildings, hasLength(2));
  });

  test('review flags bubble up to street and area', () {
    final areas = service.groupByArea([
      parcel('1', buildingId: 'x', requiresReview: true),
      parcel('2', buildingId: 'y', street: 'Rua Z'),
    ]);
    expect(areas.single.hasReview, isTrue);
    expect([for (final s in areas.single.streets) s.hasReview], [true, false]);
  });

  test('order does not depend on input order', () {
    final input = [
      parcel('1', buildingId: 'a', neighbourhood: 'Bairro B'),
      parcel('2', buildingId: 'b', postal: '3030-001'),
      parcel('3', buildingId: 'c', street: 'Rua Z', neighbourhood: 'Bairro A'),
      parcel('4', buildingId: null, postal: ''),
    ];
    expect(
      service.groupByArea(input.reversed.toList()),
      service.groupByArea(input),
    );
  });
}
