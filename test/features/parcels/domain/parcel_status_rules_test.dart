import 'package:flutter_test/flutter_test.dart';
import 'package:smart_delivery_organizer/features/parcels/domain/parcel.dart';
import 'package:smart_delivery_organizer/features/parcels/domain/parcel_status_rules.dart';

void main() {
  test('pending can move forward to any outcome', () {
    expect(allowedStatusChanges(ParcelStatus.pending), [
      ParcelStatus.outForDelivery,
      ParcelStatus.delivered,
      ParcelStatus.failed,
      ParcelStatus.returned,
    ]);
  });

  test('out for delivery can be delivered, failed or returned', () {
    expect(allowedStatusChanges(ParcelStatus.outForDelivery), [
      ParcelStatus.delivered,
      ParcelStatus.failed,
      ParcelStatus.returned,
    ]);
  });

  test('delivered can only go back to pending', () {
    expect(allowedStatusChanges(ParcelStatus.delivered), [
      ParcelStatus.pending,
    ]);
  });

  test('failed can go back to pending, be retried or returned', () {
    expect(allowedStatusChanges(ParcelStatus.failed), [
      ParcelStatus.pending,
      ParcelStatus.outForDelivery,
      ParcelStatus.returned,
    ]);
  });

  test('returned can go back to pending to undo a mis-tap', () {
    expect(allowedStatusChanges(ParcelStatus.returned), [ParcelStatus.pending]);
  });

  test('canChangeStatus follows the table', () {
    expect(
      canChangeStatus(ParcelStatus.returned, ParcelStatus.pending),
      isTrue,
    );
    expect(
      canChangeStatus(ParcelStatus.pending, ParcelStatus.pending),
      isFalse,
    );
  });
}
