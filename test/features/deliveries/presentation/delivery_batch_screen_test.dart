import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_delivery_organizer/features/deliveries/presentation/delivery_batch_cubit.dart';
import 'package:smart_delivery_organizer/features/deliveries/presentation/delivery_batch_screen.dart';

import '../../parcels/presentation/test_doubles.dart';

void main() {
  late MockDeliveryBatchRepository batches;

  setUpAll(registerFallbacks);

  setUp(() {
    batches = MockDeliveryBatchRepository();
    when(() => batches.watchAll()).thenAnswer((_) => Stream.value([batch]));
    when(() => batches.watchActive()).thenAnswer((_) => Stream.value(batch));
    when(() => batches.delete(any())).thenAnswer((_) async {});
    when(() => batches.setActive(any())).thenAnswer((_) async {});
  });

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider(
          create: (_) => DeliveryBatchCubit(batches),
          child: const DeliveryBatchScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('deleting a batch requires confirmation', (tester) async {
    await pump(tester);
    expect(find.text('Entregas 12/12/2026'), findsOneWidget);
    expect(find.text('12/12/2026 · Ativo'), findsOneWidget);

    await tester.tap(find.byTooltip('Apagar lote'));
    await tester.pumpAndSettle();
    expect(find.textContaining('todas as suas encomendas'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    verifyNever(() => batches.delete(any()));

    await tester.tap(find.byTooltip('Apagar lote'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apagar'));
    await tester.pumpAndSettle();
    verify(() => batches.delete('b1')).called(1);
  });

  testWidgets('new batch dialog proposes the default name', (tester) async {
    when(
      () => batches.create(
        name: any(named: 'name'),
        deliveryDate: any(named: 'deliveryDate'),
      ),
    ).thenAnswer((_) async => batch);
    await pump(tester);

    await tester.tap(find.text('Novo lote'));
    await tester.pumpAndSettle();
    final today = DateUtils.dateOnly(DateTime.now());
    final field = tester.widget<TextField>(find.byKey(const Key('batch-name')));
    expect(field.controller!.text, defaultBatchName(today));
    await tester.tap(find.text('Criar'));
    await tester.pumpAndSettle();

    verify(
      () => batches.create(name: defaultBatchName(today), deliveryDate: today),
    ).called(1);
    verify(() => batches.setActive('b1')).called(1);
  });
}
