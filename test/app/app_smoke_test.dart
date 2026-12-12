import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_delivery_organizer/app/app.dart';
import 'package:smart_delivery_organizer/app/di.dart';
import 'package:smart_delivery_organizer/core/database/app_database.dart';

/// Wiring check: real DI, router and repositories on an in-memory database.
///
/// Drift does real async work, which never completes inside the widget test's
/// fake clock, so database work runs under `runAsync` and frames are pumped
/// explicitly (`pumpAndSettle` would wait on spinners forever).
void main() {
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  testWidgets('boots to the dashboard and creates the first batch', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await getIt.reset();
      await configureDependencies(
        database: AppDatabase(NativeDatabase.memory()),
      );
    });

    await tester.pumpWidget(const SmartDeliveryApp());
    await settle(tester);
    expect(find.text('Sem lote ativo'), findsOneWidget);

    await tester.tap(find.text('Criar lote'));
    await settle(tester);
    await tester.tap(find.text('Novo lote').last);
    await settle(tester);
    await tester.enterText(find.byKey(const Key('batch-name')), 'Lote teste');
    await tester.tap(find.text('Criar'));
    await settle(tester);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await settle(tester);

    expect(find.text('Sem lote ativo'), findsNothing);
    expect(find.textContaining('Lote teste'), findsOneWidget);
    expect(find.text('Digitalizar encomenda'), findsOneWidget);

    // Tear down: unmount (cancels the drift stream subscriptions), let drift's
    // zero-duration cleanup timers fire on the fake clock, then close the
    // database for real.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    await tester.runAsync(() => getIt.reset());
  });
}
