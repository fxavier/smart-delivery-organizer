import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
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

  test('creates every table at schema version 2', () async {
    expect(db.schemaVersion, 2);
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

  test('upgrading from v1 adds parcels.neighbourhood and keeps rows', () async {
    final dir = await Directory.systemTemp.createTemp('sdo_migration');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/db.sqlite');

    // Build a v1 database: today's schema minus the v2 column.
    final v1 = AppDatabase(NativeDatabase(file));
    await v1.customStatement(
      "INSERT INTO delivery_batches (id, name, delivery_date, created_at) "
      "VALUES ('b1', 'Hoje', '2026-12-12', 0)",
    );
    await v1.customStatement(
      "INSERT INTO parcels (id, recipient_name, street, building_number, "
      "postal_code, city, status, scanned_at, requires_review, batch_id) "
      "VALUES ('p1', 'Ana', 'Rua A', '1', '1000-001', 'Lisboa', 'pending', "
      "0, 0, 'b1')",
    );
    await v1.customStatement('ALTER TABLE parcels DROP COLUMN neighbourhood');
    await v1.customStatement('PRAGMA user_version = 1');
    await v1.close();

    final v2 = AppDatabase(NativeDatabase(file));
    addTearDown(v2.close);
    final rows = await v2.select(v2.parcels).get();
    expect(rows.single.id, 'p1');
    expect(rows.single.neighbourhood, isNull);
    final columns = await v2.customSelect('PRAGMA table_info(parcels)').get();
    expect(
      columns.map((c) => c.read<String>('name')),
      contains('neighbourhood'),
    );
    final version = await v2.customSelect('PRAGMA user_version').getSingle();
    expect(version.data.values.single, 2);
  });
}
