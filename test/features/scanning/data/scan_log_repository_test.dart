import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_delivery_organizer/core/database/app_database.dart';
import 'package:smart_delivery_organizer/features/scanning/data/scan_log_repository_impl.dart';
import 'package:smart_delivery_organizer/features/scanning/domain/scan_log.dart';

import '../../../core/database/test_clock.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('records each scan attempt with its outcome', () async {
    final logs = ScanLogRepositoryImpl(db, clock: TestClock().now);

    await logs.add(trackingNumber: ' PT1 ', status: ScanStatus.success);
    await logs.add(status: ScanStatus.ocrFailed, errorMessage: 'Sem texto');

    final rows = await db.select(db.scanLogs).get();
    expect(
      rows.map((r) => (r.trackingNumber, r.scanStatus, r.errorMessage)),
      unorderedEquals([
        ('PT1', ScanStatus.success, null),
        (null, ScanStatus.ocrFailed, 'Sem texto'),
      ]),
    );
    expect(rows.map((r) => r.scannedAt), everyElement(isNotNull));
  });
}
