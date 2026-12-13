import 'dart:async';

import 'package:smart_delivery_organizer/core/errors/app_exception.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_delivery_organizer/features/deliveries/domain/grouping/delivery_group.dart';
import 'package:smart_delivery_organizer/features/deliveries/presentation/delivery_groups_cubit.dart';
import 'package:smart_delivery_organizer/features/parcels/domain/parcel.dart';

import '../../parcels/presentation/test_doubles.dart';

void main() {
  late MockDeliveryBatchRepository batches;
  late MockParcelRepository parcels;
  late MockDeliveryGroupingService grouping;

  final ana = parcel('1', recipientName: 'Ana Silva', trackingNumber: 'PT1');
  final rui = parcel(
    '2',
    recipientName: 'Rui Conceição',
    trackingNumber: 'PT2',
    status: ParcelStatus.delivered,
  );

  List<AreaGroup> groupsOf(List<Parcel> list) => [
    if (list.isNotEmpty)
      AreaGroup(
        key: 'Z|3000|COIMBRA',
        kind: AreaKind.postalZone,
        label: 'Zona postal 3000',
        city: 'Coimbra',
        streets: [
          StreetGroup(
            key: 's',
            label: 'Rua da Sofia',
            buildings: [
              BuildingGroup(
                key: 'bd1',
                buildingId: 'bd1',
                addressLabel: 'Rua da Sofia 10',
                floors: [
                  FloorGroup(floor: '2', label: '2.º Andar', parcels: list),
                ],
              ),
            ],
          ),
        ],
      ),
  ];

  setUpAll(registerFallbacks);

  setUp(() {
    batches = MockDeliveryBatchRepository();
    parcels = MockParcelRepository();
    grouping = MockDeliveryGroupingService();
    when(() => batches.watchActive()).thenAnswer((_) => Stream.value(batch));
    when(
      () => parcels.watchByBatch('b1'),
    ).thenAnswer((_) => Stream.value([ana, rui]));
    when(
      () => grouping.groupByArea(any(), batch: any(named: 'batch')),
    ).thenAnswer((i) => groupsOf(i.positionalArguments.first as List<Parcel>));
  });

  DeliveryGroupsCubit build() => DeliveryGroupsCubit(
    batches: batches,
    parcels: parcels,
    grouping: grouping,
  );

  blocTest<DeliveryGroupsCubit, DeliveryGroupsState>(
    'groups the active batch parcels from the stream',
    build: build,
    expect:
        () => [
          DeliveryGroupsState(
            status: GroupsStatus.ready,
            groups: groupsOf([ana, rui]),
            totalParcels: 2,
          ),
        ],
  );

  blocTest<DeliveryGroupsCubit, DeliveryGroupsState>(
    'search filters by recipient ignoring case and accents',
    build: build,
    act: (c) async {
      await pumpEventQueue();
      c.search('conceicao');
    },
    skip: 1,
    expect:
        () => [
          DeliveryGroupsState(
            status: GroupsStatus.ready,
            groups: groupsOf([rui]),
            totalParcels: 2,
            query: 'conceicao',
          ),
        ],
  );

  blocTest<DeliveryGroupsCubit, DeliveryGroupsState>(
    'search matches the bairro',
    setUp: () {
      when(() => parcels.watchByBatch('b1')).thenAnswer(
        (_) => Stream.value([ana, parcel('3', neighbourhood: 'Bairro Azul')]),
      );
    },
    build: build,
    act: (c) async {
      await pumpEventQueue();
      c.search('azul');
    },
    skip: 1,
    expect:
        () => [
          DeliveryGroupsState(
            status: GroupsStatus.ready,
            groups: groupsOf([parcel('3', neighbourhood: 'Bairro Azul')]),
            totalParcels: 2,
            query: 'azul',
          ),
        ],
  );

  blocTest<DeliveryGroupsCubit, DeliveryGroupsState>(
    'search matches tracking number; status filter narrows further',
    build: build,
    act: (c) async {
      await pumpEventQueue();
      c.search('pt');
      c.filterStatus(ParcelStatus.pending);
    },
    skip: 2,
    expect:
        () => [
          DeliveryGroupsState(
            status: GroupsStatus.ready,
            groups: groupsOf([ana]),
            totalParcels: 2,
            query: 'pt',
            statusFilter: ParcelStatus.pending,
          ),
        ],
  );

  blocTest<DeliveryGroupsCubit, DeliveryGroupsState>(
    'reports when there is no active batch',
    setUp: () {
      when(() => batches.watchActive()).thenAnswer((_) => Stream.value(null));
    },
    build: build,
    expect: () => [const DeliveryGroupsState(status: GroupsStatus.noBatch)],
  );

  blocTest<DeliveryGroupsCubit, DeliveryGroupsState>(
    'an empty active batch is ready with no groups',
    setUp: () {
      when(
        () => parcels.watchByBatch('b1'),
      ).thenAnswer((_) => Stream.value([]));
    },
    build: build,
    expect: () => [const DeliveryGroupsState(status: GroupsStatus.ready)],
  );

  blocTest<DeliveryGroupsCubit, DeliveryGroupsState>(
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
    build: build,
    act: (c) async {
      await pumpEventQueue();
      c.retry();
    },
    expect:
        () => [
          DeliveryGroupsState(
            status: GroupsStatus.failure,
            errorMessage: const DatabaseException().message,
          ),
          const DeliveryGroupsState(),
          const DeliveryGroupsState(status: GroupsStatus.noBatch),
        ],
  );

  test('a replaced source cannot emit after retry', () async {
    final oldParcels = StreamController<List<Parcel>>(sync: true);
    var calls = 0;
    when(() => batches.watchActive()).thenAnswer(
      (_) => calls++ == 0 ? Stream.value(batch) : Stream.value(null),
    );
    when(() => parcels.watchByBatch('b1')).thenAnswer((_) => oldParcels.stream);
    final cubit = build();
    await pumpEventQueue();
    oldParcels.addError(const DatabaseException());

    final after = <Object>[];
    cubit.stream.listen(after.add);
    cubit.retry();
    oldParcels.addError(const DatabaseException());
    await pumpEventQueue();

    expect(
      after.cast<DeliveryGroupsState>().map((s) => s.status),
      isNot(contains(GroupsStatus.failure)),
    );
    expect(
      cubit.state,
      const DeliveryGroupsState(status: GroupsStatus.noBatch),
    );
    await cubit.close();
    await oldParcels.close();
  });
}
