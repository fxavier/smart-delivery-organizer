import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_delivery_organizer/app/router.dart';
import 'package:smart_delivery_organizer/features/deliveries/domain/grouping/delivery_group.dart';
import 'package:smart_delivery_organizer/features/deliveries/presentation/delivery_groups_cubit.dart';
import 'package:smart_delivery_organizer/features/deliveries/presentation/delivery_groups_screen.dart';
import 'package:smart_delivery_organizer/features/parcels/domain/parcel.dart';

import '../../parcels/presentation/test_doubles.dart';

AreaGroup area(
  List<BuildingGroup> buildings, {
  String street = 'Rua da Sofia',
}) => AreaGroup(
  key: 'B|AZUL|COIMBRA',
  kind: AreaKind.neighbourhood,
  label: 'Bairro Azul',
  city: 'Coimbra',
  streets: [
    StreetGroup(
      key: 'B|AZUL|COIMBRA|$street',
      label: street,
      buildings: buildings,
    ),
  ],
);

void main() {
  setUpAll(registerFallbacks);

  testWidgets('building cards expand and collapse; rows open details', (
    tester,
  ) async {
    final batches = MockDeliveryBatchRepository();
    final parcels = MockParcelRepository();
    final grouping = MockDeliveryGroupingService();
    final ana = parcel('1', recipientName: 'Ana Silva', requiresReview: true);
    when(() => batches.watchActive()).thenAnswer((_) => Stream.value(batch));
    when(
      () => parcels.watchByBatch('b1'),
    ).thenAnswer((_) => Stream.value([ana]));
    when(
      () => grouping.groupByArea(any(), batch: any(named: 'batch')),
    ).thenReturn([
      area([
        BuildingGroup(
          key: 'bd1',
          buildingId: 'bd1',
          addressLabel: 'Rua da Sofia 10, 3000-123 Coimbra',
          floors: [
            FloorGroup(floor: '2', label: '2.º Andar', parcels: [ana]),
          ],
        ),
      ]),
    ]);
    final opened = <Object?>[];

    await tester.pumpWidget(
      MaterialApp(
        onGenerateRoute: (s) {
          if (s.name == Routes.parcelDetails) opened.add(s.arguments);
          return MaterialPageRoute<void>(builder: (_) => const Scaffold());
        },
        home: BlocProvider(
          create:
              (_) => DeliveryGroupsCubit(
                batches: batches,
                parcels: parcels,
                grouping: grouping,
              ),
          child: const DeliveryGroupsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Bairro header, then the collapsed street card.
    expect(find.text('Bairro Azul'), findsOneWidget);
    expect(find.text('Coimbra · 1 rua · 1 encomenda'), findsOneWidget);
    expect(find.text('Rua da Sofia'), findsOneWidget);
    expect(find.text('1 prédio · 1 encomenda'), findsOneWidget);
    expect(find.text('Rever'), findsNWidgets(2)); // bairro and street
    expect(find.text('Ana Silva'), findsNothing);

    await tester.tap(find.text('Rua da Sofia'));
    await tester.pumpAndSettle();
    expect(find.text('N.º 10'), findsOneWidget);
    expect(find.text('2.º Andar'), findsOneWidget);
    expect(find.text('Ana Silva'), findsOneWidget);
    expect(find.text('ESQ · TN-1'), findsOneWidget);
    expect(find.text('Pendente'), findsWidgets);

    await tester.tap(find.text('Ana Silva'));
    await tester.pumpAndSettle();
    expect(opened, ['1']);
    Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Rua da Sofia'));
    await tester.pumpAndSettle();
    expect(find.text('Ana Silva'), findsNothing);
  });

  testWidgets('typing in search filters through the cubit', (tester) async {
    final batches = MockDeliveryBatchRepository();
    final parcels = MockParcelRepository();
    final grouping = MockDeliveryGroupingService();
    when(() => batches.watchActive()).thenAnswer((_) => Stream.value(batch));
    when(
      () => parcels.watchByBatch('b1'),
    ).thenAnswer((_) => Stream.value([parcel('1')]));
    when(
      () => grouping.groupByArea(any(), batch: any(named: 'batch')),
    ).thenAnswer((i) {
      final ps = i.positionalArguments.first as List<Parcel>;
      final buildings = [
        for (final p in ps)
          BuildingGroup(
            key: p.id,
            buildingId: null,
            addressLabel: 'Morada ${p.id}',
            floors: [
              FloorGroup(floor: null, label: '-', parcels: [p]),
            ],
          ),
      ];
      return [if (ps.isNotEmpty) area(buildings, street: 'Morada 1')];
    });

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider(
          create:
              (_) => DeliveryGroupsCubit(
                batches: batches,
                parcels: parcels,
                grouping: grouping,
              ),
          child: const DeliveryGroupsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Morada 1'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('groups-search')), 'zzz');
    await tester.pumpAndSettle();

    expect(
      find.text('Nenhuma encomenda corresponde à pesquisa.'),
      findsOneWidget,
    );
    expect(find.text('Morada 1'), findsNothing);
  });
}
