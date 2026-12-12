import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_delivery_organizer/core/database/app_database.dart';
import 'package:smart_delivery_organizer/features/scanning/data/scan_log_repository_impl.dart';
import 'package:smart_delivery_organizer/features/scanning/domain/scan_log.dart';

void main() {
  final now = DateTime(2026, 4, 1, 12);
  final old = now.subtract(
    AppDatabase.scanLogRetention + const Duration(minutes: 1),
  );
  final recent = now.subtract(
    AppDatabase.scanLogRetention - const Duration(minutes: 1),
  );

  Future<void> logAt(AppDatabase db, DateTime at, String tracking) =>
      ScanLogRepositoryImpl(
        db,
        clock: () => at,
      ).add(trackingNumber: tracking, status: ScanStatus.success);

  Future<List<String?>> remaining(AppDatabase db) async =>
      (await db.select(db.scanLogs).get())
          .map((r) => r.trackingNumber)
          .toList();

  test('retention is 30 days', () {
    expect(AppDatabase.scanLogRetention, const Duration(days: 30));
  });

  test('purgeScanLogsOlderThan removes only older rows', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await logAt(db, old, 'OLD');
    await logAt(db, recent, 'NEW');

    await db.purgeScanLogsOlderThan(now.subtract(AppDatabase.scanLogRetention));

    expect(await remaining(db), ['NEW']);
  });

  test('opening the database purges expired scan logs', () async {
    final dir = await Directory.systemTemp.createTemp('sdo_retention');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/db.sqlite');

    final first = AppDatabase(NativeDatabase(file), () => old);
    await logAt(first, old, 'OLD');
    await logAt(first, recent, 'NEW');
    expect(await remaining(first), hasLength(2));
    await first.close();

    final reopened = AppDatabase(NativeDatabase(file), () => now);
    addTearDown(reopened.close);
    expect(await remaining(reopened), ['NEW']);
  });
}
