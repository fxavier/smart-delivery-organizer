import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_delivery_organizer/core/database/app_database.dart';
import 'package:smart_delivery_organizer/core/errors/app_exception.dart';
import 'package:smart_delivery_organizer/features/buildings/data/building_repository_impl.dart';
import 'package:smart_delivery_organizer/features/deliveries/data/delivery_batch_repository_impl.dart';
import 'package:smart_delivery_organizer/features/parcels/data/parcel_repository_impl.dart';
import 'package:smart_delivery_organizer/features/parcels/domain/parcel.dart';

import '../../../core/database/test_clock.dart';

ParcelDraft draft({
  String? tracking = 'PT123',
  String street = 'Rua Augusta',
  String number = '10',
  String postalCode = '1100-053',
  String city = 'Lisboa',
  String? floor = '2',
  String? apartment = 'ESQ',
}) => ParcelDraft(
  trackingNumber: tracking,
  barcodeFormat: 'code128',
  recipientName: 'Ana Silva',
  street: street,
  buildingNumber: number,
  postalCode: postalCode,
  city: city,
  floor: floor,
  apartment: apartment,
);

void main() {
  late AppDatabase db;
  late ParcelRepositoryImpl parcels;
  late BuildingRepositoryImpl buildings;
  late String batchId;
  late TestClock clock;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    clock = TestClock();
    parcels = ParcelRepositoryImpl(db, clock: clock.now);
    buildings = BuildingRepositoryImpl(db);
    final batch = await DeliveryBatchRepositoryImpl(
      db,
      clock: clock.now,
    ).create(name: 'Hoje', deliveryDate: DateTime(2026, 3, 2));
    batchId = batch.id;
  });
  tearDown(() => db.close());

  group('create', () {
    test('saves a pending parcel that can be read back', () async {
      final saved = await parcels.create(draft(), batchId: batchId);

      expect(saved.status, ParcelStatus.pending);
      expect(saved.batchId, batchId);
      expect(saved.toDraft(), draft());
      expect(saved.scannedAt, DateTime(2026, 3, 2, 8, 0, 1));
      expect(await parcels.getById(saved.id), saved);
      expect(await parcels.findByTrackingNumber('PT123'), saved);
    });

    test('rejects a tracking number already saved', () async {
      await parcels.create(draft(), batchId: batchId);

      expect(
        parcels.create(
          draft(tracking: ' PT123 ', number: '12'),
          batchId: batchId,
        ),
        throwsA(
          isA<DuplicateTrackingNumberException>().having(
            (e) => e.trackingNumber,
            'trackingNumber',
            'PT123',
          ),
        ),
      );
    });

    test('treats blank tracking numbers as absent, never duplicates', () async {
      final a = await parcels.create(draft(tracking: '  '), batchId: batchId);
      final b = await parcels.create(draft(tracking: null), batchId: batchId);

      expect(a.trackingNumber, isNull);
      expect(b.trackingNumber, isNull);
    });

    test('creates a building for a complete address', () async {
      final saved = await parcels.create(draft(), batchId: batchId);

      final all = await buildings.getAll();
      expect(all, hasLength(1));
      expect(saved.buildingId, all.single.id);
      expect(all.single.street, 'Rua Augusta');
    });

    test('reuses the building for the same normalised address', () async {
      final a = await parcels.create(draft(), batchId: batchId);
      final b = await parcels.create(
        draft(tracking: 'PT999', street: 'R. Augusta', floor: '3'),
        batchId: batchId,
      );

      expect(b.buildingId, a.buildingId);
      expect(await buildings.getAll(), hasLength(1));
    });

    test('leaves an incomplete address without a building', () async {
      final saved = await parcels.create(
        draft(postalCode: ''),
        batchId: batchId,
      );

      expect(saved.buildingId, isNull);
      expect(await buildings.getAll(), isEmpty);
    });

    test('rolls back the new building when the parcel insert fails', () async {
      // Unknown batch → FK violation on the parcel insert, after the
      // building insert ran in the same transaction.
      await expectLater(
        parcels.create(draft(), batchId: 'no-such-batch'),
        throwsA(isA<DatabaseException>()),
      );

      expect(await buildings.getAll(), isEmpty);
      expect(await parcels.findByTrackingNumber('PT123'), isNull);
    });
  });
}
