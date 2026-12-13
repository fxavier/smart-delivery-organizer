import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_delivery_organizer/app/router.dart';
import 'package:smart_delivery_organizer/features/settings/presentation/settings_screen.dart';

void main() {
  testWidgets('shows privacy info and links data deletion to batches', (
    tester,
  ) async {
    final pushed = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        onGenerateRoute: (s) {
          pushed.add(s.name!);
          return MaterialPageRoute<void>(builder: (_) => const Scaffold());
        },
        home: const SettingsScreen(version: '9.9.9'),
      ),
    );

    expect(find.text('Funciona sem internet'), findsOneWidget);
    expect(find.textContaining('apagadas logo após'), findsOneWidget);
    expect(find.textContaining('versão 9.9.9'), findsOneWidget);
    // ODbL attribution for the street positions.
    expect(find.textContaining('© OpenStreetMap contributors'), findsOneWidget);

    await tester.tap(find.text('Apagar dados'));
    await tester.pumpAndSettle();
    expect(pushed, [Routes.batches]);
  });
}
