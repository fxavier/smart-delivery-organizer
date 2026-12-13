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
  String? neighbourhood,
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
  neighbourhood: neighbourhood,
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

    test('saves and updates the bairro', () async {
      final saved = await parcels.create(
        draft(neighbourhood: 'Bairro Alto'),
        batchId: batchId,
      );
      expect((await parcels.getById(saved.id))!.neighbourhood, 'Bairro Alto');

      await parcels.updateDetails(
        saved.id,
        draft(neighbourhood: 'Bairro da Graça'),
      );
      expect(
        (await parcels.getById(saved.id))!.neighbourhood,
        'Bairro da Graça',
      );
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

    test('detects duplicates regardless of letter case', () async {
      final saved = await parcels.create(draft(), batchId: batchId);

      await expectLater(
        parcels.create(draft(tracking: 'pt123'), batchId: batchId),
        throwsA(isA<DuplicateTrackingNumberException>()),
      );
      expect(await parcels.findByTrackingNumber('pT123'), saved);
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

  test('a failed save never leaks parcel data into the error', () async {
    final d = draft();
    final error = await parcels
        .create(d, batchId: 'no-such-batch')
        .then<Object?>((_) => null, onError: (Object e) => e);

    expect(error, isA<DatabaseException>());
    final detail = (error! as DatabaseException).detail ?? '';
    for (final value in [
      d.trackingNumber!,
      d.recipientName,
      d.street,
      d.postalCode,
      d.city,
      'no-such-batch',
    ]) {
      expect(detail, isNot(contains(value)));
    }
    expect(error.toString(), isNot(contains(d.recipientName)));
  });

  group('updateDetails', () {
    test('replaces fields and keeps status, batch and scan time', () async {
      final saved = await parcels.create(draft(), batchId: batchId);
      await parcels.updateStatus(saved.id, ParcelStatus.delivered);

      final edited = draft(floor: 'RC', apartment: 'DTO');
      final updated = await parcels.updateDetails(saved.id, edited);

      expect(updated.toDraft(), edited);
      expect(updated.status, ParcelStatus.delivered);
      expect(updated.batchId, batchId);
      expect(updated.scannedAt, saved.scannedAt);
      expect(await parcels.getById(saved.id), updated);
    });

    test('keeps its own tracking number without a duplicate error', () async {
      final saved = await parcels.create(draft(), batchId: batchId);

      final updated = await parcels.updateDetails(saved.id, draft(floor: '5'));

      expect(updated.trackingNumber, 'PT123');
    });

    test('rejects a tracking number owned by another parcel', () async {
      await parcels.create(draft(), batchId: batchId);
      final other = await parcels.create(
        draft(tracking: 'PT999'),
        batchId: batchId,
      );

      expect(
        parcels.updateDetails(other.id, draft(tracking: 'PT123')),
        throwsA(isA<DuplicateTrackingNumberException>()),
      );
    });

    test('re-resolves the building from the new address', () async {
      final saved = await parcels.create(draft(), batchId: batchId);

      final moved = await parcels.updateDetails(
        saved.id,
        draft(street: 'Rua do Ouro', number: '5'),
      );
      final incomplete = await parcels.updateDetails(
        saved.id,
        draft(number: ''),
      );

      expect(moved.buildingId, isNot(saved.buildingId));
      expect(moved.buildingId, isNotNull);
      expect(incomplete.buildingId, isNull);
    });

    test('fails with NotFoundException for an unknown parcel', () {
      expect(
        parcels.updateDetails('missing', draft()),
        throwsA(
          isA<NotFoundException>().having((e) => e.what, 'what', 'encomenda'),
        ),
      );
    });
  });

  group('updateStatus', () {
    test('changes only the status', () async {
      final saved = await parcels.create(draft(), batchId: batchId);

      await parcels.updateStatus(saved.id, ParcelStatus.failed);

      expect(
        await parcels.getById(saved.id),
        saved.copyWith(status: ParcelStatus.failed),
      );
    });

    test('rejects a change the status rules forbid', () async {
      final saved = await parcels.create(draft(), batchId: batchId);
      await parcels.updateStatus(saved.id, ParcelStatus.delivered);

      await expectLater(
        parcels.updateStatus(saved.id, ParcelStatus.failed),
        throwsA(isA<InvalidStatusChangeException>()),
      );
      expect((await parcels.getById(saved.id))!.status, ParcelStatus.delivered);
    });

    test('setting the current status again is a no-op', () async {
      final saved = await parcels.create(draft(), batchId: batchId);
      await parcels.updateStatus(saved.id, ParcelStatus.delivered);

      await parcels.updateStatus(saved.id, ParcelStatus.delivered);

      expect((await parcels.getById(saved.id))!.status, ParcelStatus.delivered);
    });

    test('fails with NotFoundException for an unknown parcel', () {
      expect(
        parcels.updateStatus('missing', ParcelStatus.delivered),
        throwsA(
          isA<NotFoundException>().having((e) => e.what, 'what', 'encomenda'),
        ),
      );
    });
  });

  group('reassignBuilding', () {
    test('moves a parcel to another building and back to none', () async {
      final a = await parcels.create(draft(), batchId: batchId);
      final b = await parcels.create(
        draft(tracking: 'PT999', number: '99'),
        batchId: batchId,
      );

      await parcels.reassignBuilding(a.id, b.buildingId);
      expect((await parcels.getById(a.id))!.buildingId, b.buildingId);

      await parcels.reassignBuilding(a.id, null);
      expect((await parcels.getById(a.id))!.buildingId, isNull);
    });

    test('fails with NotFoundException for unknown ids', () async {
      final a = await parcels.create(draft(), batchId: batchId);

      await expectLater(
        parcels.reassignBuilding('missing', a.buildingId),
        throwsA(
          isA<NotFoundException>().having((e) => e.what, 'what', 'encomenda'),
        ),
      );
      await expectLater(
        parcels.reassignBuilding(a.id, 'missing'),
        throwsA(
          isA<NotFoundException>().having((e) => e.what, 'what', 'prédio'),
        ),
      );
      expect((await parcels.getById(a.id))!.buildingId, a.buildingId);
    });
  });

  group('watchByBatch', () {
    test('emits again when a parcel is added or changed', () async {
      final stream = parcels.watchByBatch(batchId);
      final emissions = expectLater(
        stream.map((ps) => ps.map((p) => p.status).toList()),
        emitsInOrder([
          isEmpty,
          [ParcelStatus.pending],
          [ParcelStatus.delivered],
        ]),
      );

      await pumpEventQueue();
      final saved = await parcels.create(draft(), batchId: batchId);
      await pumpEventQueue();
      await parcels.updateStatus(saved.id, ParcelStatus.delivered);
      await emissions;
    });

    test('only lists parcels of the requested batch', () async {
      final other = await DeliveryBatchRepositoryImpl(
        db,
        clock: clock.now,
      ).create(name: 'Amanhã', deliveryDate: DateTime(2026, 3, 3));
      await parcels.create(draft(), batchId: batchId);
      await parcels.create(draft(tracking: 'PT999'), batchId: other.id);

      final inBatch = await parcels.watchByBatch(batchId).first;
      expect(inBatch.map((p) => p.trackingNumber), ['PT123']);
    });
  });
}
