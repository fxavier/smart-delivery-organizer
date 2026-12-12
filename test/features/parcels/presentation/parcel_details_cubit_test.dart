import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_delivery_organizer/core/errors/app_exception.dart';
import 'package:smart_delivery_organizer/features/parcels/domain/parcel.dart';
import 'package:smart_delivery_organizer/features/parcels/presentation/parcel_details_cubit.dart';

import 'test_doubles.dart';

void main() {
  late MockParcelRepository parcels;
  late MockBuildingRepository buildings;
  final pending = parcel('p1');
  final delivered = pending.copyWith(status: ParcelStatus.delivered);

  setUpAll(registerFallbacks);

  setUp(() {
    parcels = MockParcelRepository();
    buildings = MockBuildingRepository();
    when(() => parcels.updateStatus(any(), any())).thenAnswer((_) async {});
  });

  ParcelDetailsCubit build() => ParcelDetailsCubit(
    parcelId: 'p1',
    parcels: parcels,
    buildings: buildings,
  );

  blocTest<ParcelDetailsCubit, ParcelDetailsState>(
    'loads the parcel',
    setUp: () {
      when(() => parcels.getById('p1')).thenAnswer((_) async => pending);
    },
    build: build,
    act: (c) => c.load(),
    expect: () => [ParcelDetailsState(parcel: pending)],
  );

  blocTest<ParcelDetailsCubit, ParcelDetailsState>(
    'reports a missing parcel',
    setUp: () {
      when(() => parcels.getById('p1')).thenAnswer((_) async => null);
    },
    build: build,
    act: (c) => c.load(),
    expect:
        () => [
          const ParcelDetailsState(
            loading: false,
            error: NotFoundException('encomenda'),
          ),
        ],
  );

  blocTest<ParcelDetailsCubit, ParcelDetailsState>(
    'marks a pending parcel delivered and reloads it',
    setUp: () {
      var calls = 0;
      when(
        () => parcels.getById('p1'),
      ).thenAnswer((_) async => calls++ == 0 ? pending : delivered);
    },
    build: build,
    act: (c) async {
      await c.load();
      await c.updateStatus(ParcelStatus.delivered);
    },
    skip: 1,
    expect:
        () => [
          ParcelDetailsState(parcel: pending, busy: true),
          ParcelDetailsState(parcel: delivered),
        ],
    verify: (_) {
      verify(
        () => parcels.updateStatus('p1', ParcelStatus.delivered),
      ).called(1);
    },
  );

  blocTest<ParcelDetailsCubit, ParcelDetailsState>(
    'back to pending is only allowed from delivered or failed',
    setUp: () {
      when(() => parcels.getById('p1')).thenAnswer((_) async => pending);
    },
    build: build,
    act: (c) async {
      await c.load();
      await c.updateStatus(ParcelStatus.pending);
    },
    skip: 1,
    expect: () => <ParcelDetailsState>[],
    verify: (_) {
      verifyNever(() => parcels.updateStatus(any(), any()));
    },
  );

  test('allowed actions follow the current status', () {
    expect(allowedStatusChanges(ParcelStatus.delivered), [
      ParcelStatus.pending,
    ]);
    expect(
      allowedStatusChanges(ParcelStatus.pending),
      containsAll([
        ParcelStatus.outForDelivery,
        ParcelStatus.delivered,
        ParcelStatus.failed,
        ParcelStatus.returned,
      ]),
    );
    expect(allowedStatusChanges(ParcelStatus.failed), [
      ParcelStatus.pending,
      ParcelStatus.outForDelivery,
      ParcelStatus.returned,
    ]);
  });

  blocTest<ParcelDetailsCubit, ParcelDetailsState>(
    'reassigns the building and surfaces repository failures',
    setUp: () {
      when(() => parcels.getById('p1')).thenAnswer((_) async => pending);
      when(
        () => parcels.reassignBuilding('p1', null),
      ).thenThrow(const DatabaseException());
    },
    build: build,
    act: (c) async {
      await c.load();
      await c.reassignBuilding(null);
    },
    skip: 2,
    expect:
        () => [
          ParcelDetailsState(parcel: pending, error: const DatabaseException()),
        ],
  );
}
