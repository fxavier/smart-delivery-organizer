import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_delivery_organizer/core/database/app_database.dart';
import 'package:smart_delivery_organizer/core/errors/app_exception.dart';
import 'package:smart_delivery_organizer/features/buildings/data/building_repository_impl.dart';
import 'package:smart_delivery_organizer/features/deliveries/data/delivery_batch_repository_impl.dart';
import 'package:smart_delivery_organizer/features/parcels/data/parcel_repository_impl.dart';
import 'package:smart_delivery_organizer/features/parcels/domain/parcel.dart';

import '../../../core/database/test_clock.dart';

void main() {
  late AppDatabase db;
  late DeliveryBatchRepositoryImpl batches;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    batches = DeliveryBatchRepositoryImpl(db, clock: TestClock().now);
  });
  tearDown(() => db.close());

  final day = DateTime(2026, 3, 2);

  test('the first batch created becomes the active one', () async {
    final created = await batches.create(name: 'Segunda', deliveryDate: day);

    expect(created.name, 'Segunda');
    expect(created.deliveryDate, day);
    expect(await batches.watchActive().first, created);
  });

  group('deliveryDate is a calendar day', () {
    Future<String> storedDay(String id) async => (await db
            .customSelect(
              'SELECT delivery_date FROM delivery_batches WHERE id = ?',
              variables: [Variable.withString(id)],
            )
            .getSingle())
        .read<String>('delivery_date');

    test('a UTC date keeps its day and reads back as local midnight', () async {
      final b = await batches.create(
        name: 'UTC',
        deliveryDate: DateTime.utc(2026, 3, 2),
      );

      expect(await storedDay(b.id), '2026-03-02');
      expect(b.deliveryDate, DateTime(2026, 3, 2));
      expect(b.deliveryDate.isUtc, isFalse);
    });

    test('a local date-time drops the time of day', () async {
      final b = await batches.create(
        name: 'Local',
        deliveryDate: DateTime(2026, 12, 31, 23, 59),
      );

      expect(await storedDay(b.id), '2026-12-31');
      expect(
        (await batches.watchAll().first).single.deliveryDate,
        DateTime(2026, 12, 31),
      );
    });
  });

  test('no active batch before any is created', () async {
    expect(await batches.watchActive().first, isNull);
  });

  test('a later batch does not steal the active slot', () async {
    final first = await batches.create(name: 'A', deliveryDate: day);
    await batches.create(name: 'B', deliveryDate: day);

    expect(await batches.watchActive().first, first);
  });

  test('history lists batches newest first', () async {
    await batches.create(name: 'A', deliveryDate: day);
    await batches.create(name: 'B', deliveryDate: day);
    await batches.create(name: 'C', deliveryDate: day);

    final all = await batches.watchAll().first;
    expect(all.map((b) => b.name), ['C', 'B', 'A']);
  });

  test('switching the active batch is observed reactively', () async {
    final a = await batches.create(name: 'A', deliveryDate: day);
    final b = await batches.create(name: 'B', deliveryDate: day);

    final seen = expectLater(batches.watchActive(), emitsThrough(b));
    await batches.setActive(b.id);
    await seen;
    expect(await batches.watchActive().first, isNot(a));
  });

  test('activating an unknown batch fails with NotFoundException', () {
    expect(
      batches.setActive('missing'),
      throwsA(isA<NotFoundException>().having((e) => e.what, 'what', 'lote')),
    );
  });

  group('delete', () {
    ParcelDraft draft(String tracking, String number) => ParcelDraft(
      trackingNumber: tracking,
      recipientName: 'Ana Silva',
      street: 'Rua Augusta',
      buildingNumber: number,
      postalCode: '1100-053',
      city: 'Lisboa',
    );

    test('removes the batch, its parcels and orphaned buildings', () async {
      final parcels = ParcelRepositoryImpl(db);
      final buildings = BuildingRepositoryImpl(db);
      final keep = await batches.create(name: 'Manter', deliveryDate: day);
      final drop = await batches.create(name: 'Apagar', deliveryDate: day);
      await parcels.create(draft('KEEP', '10'), batchId: keep.id);
      final shared = await parcels.create(
        draft('SHARED', '10'),
        batchId: drop.id,
      );
      final only = await parcels.create(draft('ONLY', '12'), batchId: drop.id);

      await batches.delete(drop.id);

      expect((await batches.watchAll().first).map((b) => b.id), [keep.id]);
      expect(await parcels.getById(shared.id), isNull);
      expect(await parcels.getById(only.id), isNull);
      expect(await parcels.findByTrackingNumber('KEEP'), isNotNull);
      expect((await buildings.getAll()).map((b) => b.buildingNumber), ['10']);
    });

    test('clears the active slot when the active batch is deleted', () async {
      final a = await batches.create(name: 'A', deliveryDate: day);

      await batches.delete(a.id);

      expect(await batches.watchActive().first, isNull);
      final b = await batches.create(name: 'B', deliveryDate: day);
      expect(await batches.watchActive().first, b);
    });

    test(
      'promotes the newest remaining batch when the active one goes',
      () async {
        final active = await batches.create(name: 'A', deliveryDate: day);
        await batches.create(name: 'B', deliveryDate: day);
        final newest = await batches.create(name: 'C', deliveryDate: day);

        await batches.delete(active.id);

        expect(await batches.watchActive().first, newest);
      },
    );

    test(
      'a dangling active id does not block activating a new batch',
      () async {
        await db
            .into(db.appSettings)
            .insert(
              AppSettingsCompanion.insert(
                key: AppSettings.activeBatchKey,
                value: 'ghost',
              ),
            );

        final created = await batches.create(name: 'Novo', deliveryDate: day);

        expect(await batches.watchActive().first, created);
      },
    );

    test('keeps the active batch when another one is deleted', () async {
      final a = await batches.create(name: 'A', deliveryDate: day);
      final b = await batches.create(name: 'B', deliveryDate: day);

      await batches.delete(b.id);

      expect(await batches.watchActive().first, a);
    });

    test('lets a deleted tracking number be scanned again', () async {
      final parcels = ParcelRepositoryImpl(db);
      final a = await batches.create(name: 'A', deliveryDate: day);
      await parcels.create(draft('PT1', '10'), batchId: a.id);

      await batches.delete(a.id);
      final b = await batches.create(name: 'B', deliveryDate: day);

      expect(
        (await parcels.create(draft('PT1', '10'), batchId: b.id)).batchId,
        b.id,
      );
    });
  });
}
