import 'package:flutter_test/flutter_test.dart';
import 'package:smart_delivery_organizer/features/buildings/domain/building_matcher.dart';

void main() {
  const m = BuildingMatcher();

  String? key(
    String street,
    String number, {
    String postal = '3000-123',
    String city = 'Coimbra',
    String? entrance,
  }) => m.keyFor(
    street: street,
    buildingNumber: number,
    postalCode: postal,
    city: city,
    entrance: entrance,
  );

  test('same address written differently → same key', () {
    expect(key('Rua da Sofia', '100'), isNotNull);
    expect(key('R. Sofia', '100'), key('Rua da Sofia', '100'));
  });

  test('different building numbers → different keys (100 vs 100A)', () {
    expect(key('Rua da Sofia', '100'), isNot(key('Rua da Sofia', '100A')));
    expect(key('Rua da Sofia', '100'), isNot(key('Rua da Sofia', '102')));
  });

  test('different postal codes are not merged', () {
    expect(
      key('Rua da Sofia', '100', postal: '3000-123'),
      isNot(key('Rua da Sofia', '100', postal: '3000-124')),
    );
  });

  test('different cities are not merged', () {
    expect(
      key('Rua da Sofia', '100', city: 'Coimbra'),
      isNot(key('Rua da Sofia', '100', city: 'Lisboa')),
    );
  });

  test('entrance distinguishes delivery locations when known', () {
    expect(
      key('Rua da Sofia', '100', entrance: 'A'),
      isNot(key('Rua da Sofia', '100', entrance: 'B')),
    );
    expect(
      key('Rua da Sofia', '100', entrance: ' '),
      key('Rua da Sofia', '100'),
    );
  });

  test('incomplete or invalid address → no key (never auto-merged)', () {
    expect(key('', '100'), isNull);
    expect(key('Rua da Sofia', 's/n'), isNull);
    expect(key('Rua da Sofia', '100', postal: '300'), isNull);
    expect(key('Rua da Sofia', '100', city: ''), isNull);
  });
}
