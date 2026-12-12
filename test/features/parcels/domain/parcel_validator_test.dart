import 'package:flutter_test/flutter_test.dart';
import 'package:smart_delivery_organizer/features/parcels/domain/parcel.dart';
import 'package:smart_delivery_organizer/features/parcels/domain/parcel_validator.dart';

void main() {
  const validator = ParcelValidator();

  ParcelDraft draft({
    String? trackingNumber = 'PT123',
    String recipientName = 'Ana Silva',
    String street = 'Rua da Sofia',
    String buildingNumber = '10',
    String postalCode = '3000-123',
    String city = 'Coimbra',
    String? floor = '2',
  }) => ParcelDraft(
    trackingNumber: trackingNumber,
    recipientName: recipientName,
    street: street,
    buildingNumber: buildingNumber,
    postalCode: postalCode,
    city: city,
    floor: floor,
  );

  test('a complete draft is valid with no warnings', () {
    final result = validator.validate(draft());
    expect(result.isValid, isTrue);
    expect(result.errors, isEmpty);
    expect(result.warnings, isEmpty);
  });

  test('blank required fields are blocking errors', () {
    final result = validator.validate(
      draft(
        recipientName: ' ',
        street: '',
        buildingNumber: '',
        postalCode: '',
        city: '',
      ),
    );
    expect(result.isValid, isFalse);
    expect(result.errors.keys, {
      ParcelField.recipientName,
      ParcelField.street,
      ParcelField.buildingNumber,
      ParcelField.postalCode,
      ParcelField.city,
    });
    expect(result.errors[ParcelField.recipientName], 'Indique o destinatário.');
  });

  test('an invalid postal code blocks saving', () {
    final result = validator.validate(draft(postalCode: '300-12'));
    expect(result.isValid, isFalse);
    expect(
      result.errors[ParcelField.postalCode],
      'Código postal inválido (formato 0000-000).',
    );
  });

  test('a postal code without dash is accepted', () {
    expect(validator.validate(draft(postalCode: '3000123')).isValid, isTrue);
  });

  test('missing tracking number and unknown floor are warnings only', () {
    final result = validator.validate(draft(trackingNumber: null, floor: null));
    expect(result.isValid, isTrue);
    expect(result.warnings.keys, {
      ParcelField.trackingNumber,
      ParcelField.floor,
    });
    expect(result.warnings[ParcelField.floor], 'Piso desconhecido.');
  });
}
