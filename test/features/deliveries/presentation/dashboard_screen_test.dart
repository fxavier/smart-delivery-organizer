import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_delivery_organizer/app/router.dart';
import 'package:smart_delivery_organizer/core/errors/app_exception.dart';
import 'package:smart_delivery_organizer/features/deliveries/presentation/dashboard_cubit.dart';
import 'package:smart_delivery_organizer/features/deliveries/presentation/dashboard_screen.dart';
import 'package:smart_delivery_organizer/features/parcels/domain/parcel.dart';

import '../../parcels/presentation/test_doubles.dart';

void main() {
  late MockDeliveryBatchRepository batches;
  late MockParcelRepository parcels;

  setUp(() {
    batches = MockDeliveryBatchRepository();
    parcels = MockParcelRepository();
  });

  Future<List<String>> pump(WidgetTester tester) async {
    final pushed = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        onGenerateRoute: (s) {
          pushed.add(s.name!);
          return MaterialPageRoute<void>(builder: (_) => const Scaffold());
        },
        home: BlocProvider(
          create: (_) => DashboardCubit(batches: batches, parcels: parcels),
          child: const DashboardScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return pushed;
  }

  testWidgets('renders the active batch totals', (tester) async {
    when(() => batches.watchActive()).thenAnswer((_) => Stream.value(batch));
    when(() => parcels.watchByBatch('b1')).thenAnswer(
      (_) => Stream.value([
        parcel('1', buildingId: 'bd1'),
        parcel('2', buildingId: 'bd2', status: ParcelStatus.delivered),
        parcel('3', buildingId: null, requiresReview: true),
      ]),
    );
    final pushed = await pump(tester);

    expect(find.text('Entregas 12/12/2026'), findsOneWidget);
    expect(find.byKey(const Key('stat-parcels')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('stat-parcels')),
        matching: find.text('3'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('stat-buildings')),
        matching: find.text('2'),
      ),
      findsOneWidget,
    );
    expect(find.text('+1 sem prédio'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('stat-review')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Digitalizar encomenda'));
    await tester.pumpAndSettle();
    expect(pushed, [Routes.scanner]);
  });

  testWidgets('prompts to create a batch when none is active', (tester) async {
    when(() => batches.watchActive()).thenAnswer((_) => Stream.value(null));
    final pushed = await pump(tester);

    expect(find.text('Sem lote ativo'), findsOneWidget);
    expect(find.text('Digitalizar encomenda'), findsNothing);
    await tester.tap(find.text('Criar lote'));
    await tester.pumpAndSettle();
    expect(pushed, [Routes.batches]);
  });

  testWidgets('failure offers a retry that resubscribes', (tester) async {
    var calls = 0;
    when(() => batches.watchActive()).thenAnswer(
      (_) =>
          calls++ == 0
              ? Stream.error(const DatabaseException())
              : Stream.value(null),
    );
    await pump(tester);
    expect(find.text(const DatabaseException().message), findsOneWidget);

    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();
    expect(find.text('Sem lote ativo'), findsOneWidget);
  });
}
