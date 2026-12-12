import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_delivery_organizer/features/buildings/domain/building.dart';
import 'package:smart_delivery_organizer/features/parcels/domain/parcel.dart';
import 'package:smart_delivery_organizer/features/parcels/presentation/parcel_details_cubit.dart';
import 'package:smart_delivery_organizer/features/parcels/presentation/parcel_details_screen.dart';

import 'test_doubles.dart';

void main() {
  late MockParcelRepository parcels;
  late MockBuildingRepository buildings;

  setUpAll(registerFallbacks);

  setUp(() {
    parcels = MockParcelRepository();
    buildings = MockBuildingRepository();
    when(() => parcels.updateStatus(any(), any())).thenAnswer((_) async {});
    when(() => parcels.reassignBuilding(any(), any())).thenAnswer((_) async {});
  });

  Future<void> pump(WidgetTester tester, Parcel p) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    when(() => parcels.getById('p1')).thenAnswer((_) async => p);
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider(
          create:
              (_) => ParcelDetailsCubit(
                parcelId: 'p1',
                parcels: parcels,
                buildings: buildings,
              )..load(),
          child: const ParcelDetailsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows the parcel and marks it delivered', (tester) async {
    await pump(tester, parcel('p1'));

    expect(find.text('Ana Silva'), findsOneWidget);
    expect(find.text('2.º Andar'), findsOneWidget);
    expect(find.text('Voltar a pendente'), findsNothing);

    await tester.tap(find.text('Marcar entregue'));
    await tester.pumpAndSettle();

    verify(() => parcels.updateStatus('p1', ParcelStatus.delivered)).called(1);
  });

  testWidgets('back to pending asks for confirmation first', (tester) async {
    await pump(tester, parcel('p1', status: ParcelStatus.delivered));

    await tester.tap(find.text('Voltar a pendente'));
    await tester.pumpAndSettle();
    expect(find.text('Voltar a pendente?'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    verifyNever(() => parcels.updateStatus(any(), any()));

    await tester.tap(find.text('Voltar a pendente'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Voltar a pendente'));
    await tester.pumpAndSettle();
    verify(() => parcels.updateStatus('p1', ParcelStatus.pending)).called(1);
  });

  testWidgets('marking returned asks for confirmation first', (tester) async {
    await pump(tester, parcel('p1'));

    await tester.tap(find.text('Devolvida'));
    await tester.pumpAndSettle();
    expect(find.text('Marcar como devolvida?'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    verifyNever(() => parcels.updateStatus(any(), any()));

    await tester.tap(find.text('Devolvida'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Marcar devolvida'));
    await tester.pumpAndSettle();
    verify(() => parcels.updateStatus('p1', ParcelStatus.returned)).called(1);
  });

  testWidgets('a returned parcel can go back to pending with confirmation', (
    tester,
  ) async {
    await pump(tester, parcel('p1', status: ParcelStatus.returned));

    await tester.tap(find.text('Voltar a pendente'));
    await tester.pumpAndSettle();
    expect(find.text('Voltar a pendente?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Voltar a pendente'));
    await tester.pumpAndSettle();
    verify(() => parcels.updateStatus('p1', ParcelStatus.pending)).called(1);
  });

  testWidgets('reassigns to another building or detaches it', (tester) async {
    when(() => buildings.getAll()).thenAnswer(
      (_) async => const [
        Building(
          id: 'bd2',
          street: 'Rua Direita',
          buildingNumber: '5',
          postalCode: '3000-100',
          city: 'Coimbra',
          normalizedKey: 'k',
        ),
      ],
    );
    await pump(tester, parcel('p1'));

    await tester.tap(find.text('Alterar prédio'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rua Direita 5'));
    await tester.pumpAndSettle();
    verify(() => parcels.reassignBuilding('p1', 'bd2')).called(1);

    await tester.tap(find.text('Alterar prédio'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nenhum (separar)'));
    await tester.pumpAndSettle();
    verify(() => parcels.reassignBuilding('p1', null)).called(1);
  });
}
