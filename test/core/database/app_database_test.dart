import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_delivery_organizer/core/database/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<List<String>> names(String type) async {
    final rows =
        await db
            .customSelect(
              "SELECT name FROM sqlite_master WHERE type = ? "
              "AND name NOT LIKE 'sqlite_%'",
              variables: [Variable.withString(type)],
            )
            .get();
    return rows.map((r) => r.read<String>('name')).toList();
  }

  test('creates every table at schema version 1', () async {
    expect(db.schemaVersion, 1);
    expect(
      await names('table'),
      containsAll([
        'delivery_batches',
        'buildings',
        'parcels',
        'scan_logs',
        'app_settings',
      ]),
    );
  });

  test('creates the parcel indexes', () async {
    final indexes = await names('index');
    expect(
      indexes,
      containsAll(['parcels_batch_id_idx', 'parcels_building_id_idx']),
    );
    expect(indexes, isNot(contains('parcels_status_idx')));
  });

  test('enforces foreign keys on open', () async {
    final row = await db.customSelect('PRAGMA foreign_keys').getSingle();
    expect(row.data.values.single, 1);
  });
}
