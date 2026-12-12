import 'dart:async';

import 'package:smart_delivery_organizer/core/errors/app_exception.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_delivery_organizer/features/deliveries/domain/delivery_batch.dart';
import 'package:smart_delivery_organizer/features/deliveries/presentation/dashboard_cubit.dart';
import 'package:smart_delivery_organizer/features/parcels/domain/parcel.dart';

import '../../parcels/presentation/test_doubles.dart';

void main() {
  late MockDeliveryBatchRepository batches;
  late MockParcelRepository parcels;

  setUp(() {
    batches = MockDeliveryBatchRepository();
    parcels = MockParcelRepository();
  });

  blocTest<DashboardCubit, DashboardState>(
    'emits noBatch when there is no active batch',
    setUp: () {
      when(() => batches.watchActive()).thenAnswer((_) => Stream.value(null));
    },
    build: () => DashboardCubit(batches: batches, parcels: parcels),
    expect: () => [const DashboardNoBatch()],
  );

  blocTest<DashboardCubit, DashboardState>(
    'summarises the active batch parcels',
    setUp: () {
      when(() => batches.watchActive()).thenAnswer((_) => Stream.value(batch));
      when(() => parcels.watchByBatch('b1')).thenAnswer(
        (_) => Stream.value([
          parcel('1', buildingId: 'bd1'),
          parcel('2', buildingId: 'bd1', status: ParcelStatus.delivered),
          parcel('3', buildingId: 'bd2', requiresReview: true),
          parcel('4', buildingId: null, status: ParcelStatus.outForDelivery),
          parcel('5', buildingId: null, status: ParcelStatus.failed),
        ]),
      );
    },
    build: () => DashboardCubit(batches: batches, parcels: parcels),
    expect:
        () => [
          DashboardReady(
            batch: batch,
            summary: const DashboardSummary(
              parcels: 5,
              buildings: 2,
              unmatched: 2,
              pending: 3,
              delivered: 1,
              requiresReview: 1,
            ),
          ),
        ],
  );

  test('switches parcel subscription when the active batch changes', () async {
    final active = StreamController<DeliveryBatch?>();
    final other = DeliveryBatch(
      id: 'b2',
      name: 'Outro',
      deliveryDate: DateTime(2026, 12, 13),
      createdAt: DateTime(2026, 12, 13),
    );
    when(() => batches.watchActive()).thenAnswer((_) => active.stream);
    when(
      () => parcels.watchByBatch('b1'),
    ).thenAnswer((_) => Stream.value([parcel('1')]));
    when(() => parcels.watchByBatch('b2')).thenAnswer((_) => Stream.value([]));
    final cubit = DashboardCubit(batches: batches, parcels: parcels);

    active.add(batch);
    await pumpEventQueue();
    expect((cubit.state as DashboardReady).summary.parcels, 1);
    active.add(other);
    await pumpEventQueue();
    expect((cubit.state as DashboardReady).batch, other);
    expect((cubit.state as DashboardReady).summary.parcels, 0);

    await cubit.close();
    await active.close();
  });

  blocTest<DashboardCubit, DashboardState>(
    'retry resubscribes after a failure',
    setUp: () {
      var calls = 0;
      when(() => batches.watchActive()).thenAnswer(
        (_) =>
            calls++ == 0
                ? Stream.error(const DatabaseException())
                : Stream.value(null),
      );
    },
    build: () => DashboardCubit(batches: batches, parcels: parcels),
    act: (c) async {
      await pumpEventQueue();
      c.retry();
    },
    expect:
        () => [
          DashboardFailure(const DatabaseException().message),
          const DashboardLoading(),
          const DashboardNoBatch(),
        ],
  );

  test('a replaced source cannot emit after retry', () async {
    final oldParcels = StreamController<List<Parcel>>(sync: true);
    var calls = 0;
    when(() => batches.watchActive()).thenAnswer(
      (_) => calls++ == 0 ? Stream.value(batch) : Stream.value(null),
    );
    when(() => parcels.watchByBatch('b1')).thenAnswer((_) => oldParcels.stream);
    final cubit = DashboardCubit(batches: batches, parcels: parcels);
    await pumpEventQueue();
    oldParcels.addError(const DatabaseException());

    final after = <Object>[];
    cubit.stream.listen(after.add);
    cubit.retry();
    oldParcels.addError(const DatabaseException());
    await pumpEventQueue();

    expect(after, isNot(contains(isA<DashboardFailure>())));
    expect(cubit.state, isA<DashboardNoBatch>());
    await cubit.close();
    await oldParcels.close();
  });
}
