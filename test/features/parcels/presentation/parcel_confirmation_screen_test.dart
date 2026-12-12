import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_delivery_organizer/app/router.dart';
import 'package:smart_delivery_organizer/core/errors/app_exception.dart';
import 'package:smart_delivery_organizer/features/parcels/domain/parcel.dart';
import 'package:smart_delivery_organizer/features/parcels/presentation/parcel_confirmation_cubit.dart';
import 'package:smart_delivery_organizer/features/parcels/presentation/parcel_confirmation_screen.dart';
import 'package:smart_delivery_organizer/features/scanning/domain/extraction/extracted_parcel_data.dart';
import 'package:smart_delivery_organizer/features/scanning/domain/scan_draft.dart';

import 'test_doubles.dart';

void main() {
  late MockParcelRepository parcels;
  late MockDeliveryBatchRepository batches;

  setUpAll(registerFallbacks);

  setUp(() {
    parcels = MockParcelRepository();
    batches = MockDeliveryBatchRepository();
    when(() => batches.watchActive()).thenAnswer((_) => Stream.value(batch));
  });

  const scan = ScanDraft(
    trackingNumber: 'PT123',
    extracted: ExtractedParcelData(
      recipientName: 'Ana Silva',
      street: 'Rua da Sofia',
      buildingNumber: '10',
      postalCode: '3000-12',
      city: 'Coimbra',
      warnings: [
        ExtractionWarning(
          ExtractionField.postalCode,
          WarningKind.invalid,
          'Código postal ilegível.',
        ),
      ],
      rawText: 'ANA SILVA',
    ),
  );

  Future<List<String>> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final pushed = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        onGenerateRoute: (s) {
          pushed.add(s.name!);
          return MaterialPageRoute<void>(builder: (_) => const Scaffold());
        },
        home: BlocProvider(
          create:
              (_) => ParcelConfirmationCubit.create(
                scan: scan,
                parcels: parcels,
                batches: batches,
              ),
          child: const ParcelConfirmationScreen(),
        ),
      ),
    );
    return pushed;
  }

  Future<void> tapSave(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Confirmar e guardar'));
    await tester.tap(find.text('Confirmar e guardar'));
    await tester.pumpAndSettle();
  }

  testWidgets('shows extraction warnings and blocks an invalid postal code', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('Verifique os dados lidos da etiqueta.'), findsOneWidget);
    expect(find.text('Código postal ilegível.'), findsOneWidget);
    final review = tester.widget<SwitchListTile>(find.byType(SwitchListTile));
    expect(review.value, isTrue);

    await tapSave(tester);

    expect(
      find.text('Código postal inválido (formato 0000-000).'),
      findsOneWidget,
    );
    verifyNever(() => parcels.create(any(), batchId: any(named: 'batchId')));
  });

  testWidgets('saves after correcting the postal code and goes back to scan', (
    tester,
  ) async {
    when(
      () => parcels.create(any(), batchId: any(named: 'batchId')),
    ).thenAnswer((_) async => parcel('p1'));
    final pushed = await pump(tester);

    await tester.enterText(
      find.byKey(const Key('field-postalCode')),
      '3000-123',
    );
    await tapSave(tester);

    final saved =
        verify(
          () => parcels.create(captureAny(), batchId: 'b1'),
        ).captured.single;
    expect((saved as ParcelDraft).postalCode, '3000-123');
    expect(pushed, [Routes.scanner]);
    expect(find.text('Encomenda guardada'), findsOneWidget);
  });

  testWidgets('shows a duplicate tracking number clearly', (tester) async {
    when(
      () => parcels.create(any(), batchId: any(named: 'batchId')),
    ).thenThrow(const DuplicateTrackingNumberException('PT123'));
    await pump(tester);

    await tester.enterText(
      find.byKey(const Key('field-postalCode')),
      '3000-123',
    );
    await tapSave(tester);

    expect(find.text('A encomenda PT123 já foi registada.'), findsOneWidget);
  });
}
