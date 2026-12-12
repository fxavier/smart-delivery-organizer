import 'dart:async';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_delivery_organizer/core/errors/app_exception.dart';
import 'package:smart_delivery_organizer/features/deliveries/domain/delivery_batch.dart';
import 'package:smart_delivery_organizer/features/deliveries/presentation/delivery_batch_cubit.dart';

import '../../parcels/presentation/test_doubles.dart';

void main() {
  late MockDeliveryBatchRepository batches;
  final older = DeliveryBatch(
    id: 'b0',
    name: 'Entregas 11/12/2026',
    deliveryDate: DateTime(2026, 12, 11),
    createdAt: DateTime(2026, 12, 11),
  );

  setUpAll(registerFallbacks);

  setUp(() {
    batches = MockDeliveryBatchRepository();
    when(
      () => batches.watchAll(),
    ).thenAnswer((_) => Stream.value([batch, older]));
    when(() => batches.watchActive()).thenAnswer((_) => Stream.value(batch));
    when(() => batches.setActive(any())).thenAnswer((_) async {});
    when(() => batches.delete(any())).thenAnswer((_) async {});
  });

  test('default batch name uses dd/MM/yyyy', () {
    expect(defaultBatchName(DateTime(2026, 3, 7)), 'Entregas 07/03/2026');
  });

  blocTest<DeliveryBatchCubit, DeliveryBatchState>(
    'lists batches and marks the active one',
    build: () => DeliveryBatchCubit(batches),
    wait: Duration.zero,
    verify:
        (c) => expect(
          c.state,
          DeliveryBatchState(
            loading: false,
            batches: [batch, older],
            activeId: 'b1',
          ),
        ),
  );

  blocTest<DeliveryBatchCubit, DeliveryBatchState>(
    'creating a batch makes it active',
    setUp: () {
      when(
        () => batches.create(
          name: any(named: 'name'),
          deliveryDate: any(named: 'deliveryDate'),
        ),
      ).thenAnswer((_) async => older);
    },
    build: () => DeliveryBatchCubit(batches),
    act:
        (c) => c.create(name: ' Lote X ', deliveryDate: DateTime(2026, 12, 11)),
    verify: (_) {
      verify(
        () => batches.create(
          name: 'Lote X',
          deliveryDate: DateTime(2026, 12, 11),
        ),
      ).called(1);
      verify(() => batches.setActive('b0')).called(1);
    },
  );

  blocTest<DeliveryBatchCubit, DeliveryBatchState>(
    'switches the active batch and deletes a batch',
    build: () => DeliveryBatchCubit(batches),
    act: (c) async {
      await c.setActive('b0');
      await c.delete('b1');
    },
    verify: (_) {
      verify(() => batches.setActive('b0')).called(1);
      verify(() => batches.delete('b1')).called(1);
    },
  );

  blocTest<DeliveryBatchCubit, DeliveryBatchState>(
    'surfaces repository failures',
    setUp: () {
      when(() => batches.delete(any())).thenThrow(const DatabaseException());
    },
    build: () => DeliveryBatchCubit(batches),
    act: (c) async {
      await pumpEventQueue();
      await c.delete('b1');
    },
    verify: (c) => expect(c.state.error, const DatabaseException()),
  );

  test('does not emit when closed while a write is pending', () async {
    final pendingDelete = Completer<void>();
    when(() => batches.delete(any())).thenAnswer((_) => pendingDelete.future);
    final cubit = DeliveryBatchCubit(batches);
    await pumpEventQueue();
    final states = <DeliveryBatchState>[];
    cubit.stream.listen(states.add);

    final delete = cubit.delete('b1');
    await cubit.close();
    pendingDelete.completeError(const DatabaseException());

    await expectLater(delete, completes);
    expect(states, isEmpty);
  });
}
