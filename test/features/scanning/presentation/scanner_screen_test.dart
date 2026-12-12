import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_delivery_organizer/app/router.dart';
import 'package:smart_delivery_organizer/core/errors/app_exception.dart';
import 'package:smart_delivery_organizer/features/scanning/domain/scan_draft.dart';
import 'package:smart_delivery_organizer/features/scanning/presentation/scanner_cubit.dart';
import 'package:smart_delivery_organizer/features/scanning/presentation/scanner_screen.dart';
import 'package:smart_delivery_organizer/features/scanning/presentation/scanner_state.dart';

const _read = TrackingRead('05123456789012', 'code128');

class _MockScannerCubit extends MockCubit<ScannerState>
    implements ScannerCubit {}

void main() {
  late _MockScannerCubit cubit;
  late List<RouteSettings> pushed;
  late List<Rect> windows;

  setUp(() {
    cubit = _MockScannerCubit();
    pushed = [];
    windows = [];
    when(() => cubit.start()).thenAnswer((_) async {});
    when(() => cubit.toggleTorch()).thenAnswer((_) async {});
    when(() => cubit.onAppPaused()).thenAnswer((_) async {});
    when(() => cubit.onAppResumed()).thenAnswer((_) async {});
    when(() => cubit.openLabelCamera()).thenAnswer((_) async {});
    when(() => cubit.captureLabel()).thenAnswer((_) async {});
    when(() => cubit.continueWithoutPhoto()).thenAnswer((_) async {});
    when(() => cubit.resumeScanning()).thenAnswer((_) async {});
    when(
      () => cubit.submitManualTracking(any()),
    ).thenAnswer((_) async => ManualEntryResult.accepted);
  });

  Future<void> pump(WidgetTester tester, ScannerState state) async {
    when(() => cubit.state).thenReturn(state);
    await tester.pumpWidget(const SizedBox()); // fresh tree per state
    await tester.pumpWidget(
      MaterialApp(
        onGenerateRoute: (settings) {
          pushed.add(settings);
          return MaterialPageRoute<void>(
            settings: settings,
            builder:
                (_) =>
                    settings.name == Routes.confirmParcel
                        ? const Text('confirm-page')
                        : BlocProvider<ScannerCubit>.value(
                          value: cubit,
                          child: ScannerScreen(
                            barcodePreview: (_, window) {
                              windows.add(window);
                              return const SizedBox.expand(
                                key: Key('fake-barcode-area'),
                                child: Text('fake-barcode'),
                              );
                            },
                            labelPreview: (_) => const Text('fake-label'),
                          ),
                        ),
          );
        },
      ),
    );
    await tester.pump();
  }

  group('scanning', () {
    testWidgets(
      'shows the live preview, pt-PT guidance, torch and manual entry',
      (tester) async {
        await pump(tester, const ScannerScanning());

        expect(find.text('fake-barcode'), findsOneWidget);
        expect(
          find.text('Aponte a câmara para o código de barras da etiqueta.'),
          findsOneWidget,
        );
        expect(find.text('Introduzir manualmente'), findsOneWidget);
        verify(() => cubit.start()).called(1);

        await tester.tap(find.byTooltip('Lanterna'));
        verify(() => cubit.toggleTorch()).called(1);
      },
    );

    testWidgets('app going to background is forwarded to the cubit', (
      tester,
    ) async {
      await pump(tester, const ScannerScanning());

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      verify(() => cubit.onAppPaused()).called(greaterThanOrEqualTo(1));

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      verify(() => cubit.onAppResumed()).called(1);
    });
  });

  test('scanWindowFor: centred band, 80% wide, never larger than the area', () {
    expect(
      scanWindowFor(const Size(400, 600)),
      Rect.fromCenter(center: const Offset(200, 300), width: 320, height: 160),
    );
    final narrow = scanWindowFor(const Size(400, 100));
    expect(narrow.height, lessThanOrEqualTo(100));
    expect(narrow.center, const Offset(200, 50));
  });

  testWidgets('the barcode preview is limited to the visible scan window', (
    tester,
  ) async {
    await pump(tester, const ScannerScanning());

    final area = tester.getSize(find.byKey(const Key('fake-barcode-area')));
    expect(windows.last, scanWindowFor(area));
  });

  testWidgets('a rejected barcode is explained while scanning continues', (
    tester,
  ) async {
    await pump(tester, const ScannerScanning(invalidBarcodeRead: true));

    expect(
      find.text('Código lido não parece um número de seguimento.'),
      findsOneWidget,
    );
    expect(find.text('fake-barcode'), findsOneWidget);
  });

  group('manual entry dialog', () {
    testWidgets('a number the cubit rejects keeps the dialog open with a '
        'pt-PT message', (tester) async {
      when(
        () => cubit.submitManualTracking(any()),
      ).thenAnswer((_) async => ManualEntryResult.invalid);
      await pump(tester, const ScannerScanning());
      await tester.tap(find.text('Introduzir manualmente'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'ab');
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();

      expect(
        find.text('Introduza entre 6 e 40 letras ou algarismos.'),
        findsOneWidget,
      );
      expect(find.byType(AlertDialog), findsOneWidget);
      verify(() => cubit.submitManualTracking('ab')).called(1);
    });

    testWidgets('a busy scanner asks the courier to wait', (tester) async {
      when(
        () => cubit.submitManualTracking(any()),
      ).thenAnswer((_) async => ManualEntryResult.unavailable);
      await pump(tester, const ScannerScanning());
      await tester.tap(find.text('Introduzir manualmente'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'AB123456');
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();

      expect(find.text('Aguarde — leitura em curso.'), findsOneWidget);
      expect(
        find.text('Introduza entre 6 e 40 letras ou algarismos.'),
        findsNothing,
      );
    });

    testWidgets('submits the normalised number and closes', (tester) async {
      await pump(tester, const ScannerScanning());
      await tester.tap(find.text('Introduzir manualmente'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), ' ab123456 ');
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();

      verify(() => cubit.submitManualTracking(' ab123456 ')).called(1);
      expect(find.byType(AlertDialog), findsNothing);
    });
  });

  group('after a barcode', () {
    testWidgets(
      'a new tracking number offers photo or continue without photo',
      (tester) async {
        await pump(
          tester,
          const ScannerBarcodeDetected(
            TrackingRead('05123456789012', 'code128'),
            isDuplicate: false,
          ),
        );

        expect(find.text('Código lido: 05123456789012'), findsOneWidget);
        expect(find.text('Continuar sem foto'), findsOneWidget);

        await tester.tap(find.text('Fotografar etiqueta'));
        verify(() => cubit.openLabelCamera()).called(1);

        await tester.tap(find.text('Continuar sem foto'));
        verify(() => cubit.continueWithoutPhoto()).called(1);
      },
    );

    testWidgets('a duplicate cannot proceed', (tester) async {
      await pump(
        tester,
        const ScannerBarcodeDetected(
          TrackingRead('05123456789012', 'code128'),
          isDuplicate: true,
        ),
      );

      expect(
        find.text('A encomenda 05123456789012 já foi registada.'),
        findsOneWidget,
      );
      expect(find.text('Fotografar etiqueta'), findsNothing);
      expect(find.text('Continuar sem foto'), findsNothing);

      await tester.tap(find.text('Ler outra encomenda'));
      verify(() => cubit.resumeScanning()).called(1);
    });
  });

  group('label photo', () {
    testWidgets('capturing shows the label preview and a shutter', (
      tester,
    ) async {
      await pump(tester, const ScannerCapturingLabel(_read));

      expect(find.text('fake-label'), findsOneWidget);
      expect(find.text('fake-barcode'), findsNothing);
      expect(find.byTooltip('Lanterna'), findsNothing);

      await tester.tap(find.text('Tirar foto'));
      verify(() => cubit.captureLabel()).called(1);
    });

    testWidgets('in-flight states offer no actions', (tester) async {
      for (final state in const [
        ScannerOpeningLabelCamera(_read),
        ScannerCapturingPhoto(_read),
        ScannerProcessingOcr(_read),
      ]) {
        await pump(tester, state);
        expect(find.byType(FilledButton), findsNothing, reason: '$state');
        expect(find.byType(OutlinedButton), findsNothing, reason: '$state');
        expect(find.byType(TextButton), findsNothing, reason: '$state');
      }
    });

    testWidgets('opening and taking the photo show progress text', (
      tester,
    ) async {
      await pump(tester, const ScannerOpeningLabelCamera(_read));
      expect(find.text('A abrir a câmara…'), findsOneWidget);

      await pump(tester, const ScannerCapturingPhoto(_read));
      expect(find.text('A tirar a foto…'), findsOneWidget);
      expect(find.text('fake-label'), findsOneWidget);
    });

    testWidgets('processing shows progress text', (tester) async {
      await pump(tester, const ScannerProcessingOcr(_read));

      expect(find.text('A ler a etiqueta…'), findsOneWidget);
    });
  });

  group('failures', () {
    testWidgets('permission denied explains and still allows manual entry', (
      tester,
    ) async {
      await pump(
        tester,
        const ScannerFailure(
          CameraPermissionDeniedException(),
          recoverable: false,
        ),
      );

      expect(
        find.textContaining('Autorize a câmara nas definições'),
        findsOneWidget,
      );
      expect(find.text('Introduzir manualmente'), findsOneWidget);
      expect(find.text('Tentar novamente'), findsNothing);
    });

    testWidgets('label camera failure keeps continue without photo', (
      tester,
    ) async {
      await pump(
        tester,
        const ScannerFailure(
          CameraUnavailableException(),
          recoverable: true,
          read: _read,
        ),
      );

      expect(find.text('Não foi possível iniciar a câmara.'), findsOneWidget);
      await tester.tap(find.text('Tentar novamente'));
      verify(() => cubit.openLabelCamera()).called(1);
      expect(find.text('Continuar sem foto'), findsOneWidget);
    });
  });

  testWidgets('completed replaces the scanner with the confirmation form', (
    tester,
  ) async {
    const draft = ScanDraft(
      trackingNumber: '05123456789012',
      barcodeFormat: 'code128',
    );
    whenListen(
      cubit,
      Stream<ScannerState>.value(const ScannerCompleted(draft)),
      initialState: const ScannerScanning(),
    );
    await pump(tester, const ScannerScanning());
    await tester.pumpAndSettle();

    expect(find.text('confirm-page'), findsOneWidget);
    expect(pushed.last.name, Routes.confirmParcel);
    expect(pushed.last.arguments, draft);
  });
}
