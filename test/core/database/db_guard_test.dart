import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_delivery_organizer/core/database/app_database.dart';
import 'package:smart_delivery_organizer/core/database/db_guard.dart';
import 'package:smart_delivery_organizer/core/errors/app_exception.dart';
import 'package:smart_delivery_organizer/features/parcels/domain/parcel.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db
        .into(db.deliveryBatches)
        .insert(
          DeliveryBatchesCompanion.insert(
            id: 'b',
            name: 'b',
            deliveryDate: DateTime(2026),
            createdAt: DateTime(2026),
          ),
        );
  });
  tearDown(() => db.close());

  Future<int> insertParcel(String id, {String tracking = 'PT1'}) => db
      .into(db.parcels)
      .insert(
        ParcelsCompanion.insert(
          id: id,
          trackingNumber: Value(tracking),
          recipientName: 'x',
          street: 'x',
          buildingNumber: '1',
          postalCode: '1000-001',
          city: 'x',
          status: ParcelStatus.pending,
          scannedAt: DateTime(2026),
          batchId: 'b',
        ),
      );

  test('a lost UNIQUE race on tracking number is a duplicate', () async {
    await insertParcel('p1');

    expect(
      guardDb(() => insertParcel('p2'), trackingNumber: 'PT1'),
      throwsA(
        isA<DuplicateTrackingNumberException>().having(
          (e) => e.trackingNumber,
          'trackingNumber',
          'PT1',
        ),
      ),
    );
  });

  test('any other driver failure becomes DatabaseException', () async {
    await insertParcel('p1');

    expect(
      guardDb(() => insertParcel('p1'), trackingNumber: 'PT1'),
      throwsA(isA<DatabaseException>()),
    );
    expect(
      guardDb(() => db.customStatement('SELECT * FROM nope')),
      throwsA(isA<DatabaseException>()),
    );
  });

  test('domain exceptions pass through untouched', () {
    expect(
      guardDb<void>(() async => throw const NotFoundException('x')),
      throwsA(isA<NotFoundException>()),
    );
  });

  test('driver Errors become DatabaseException without their message', () {
    expect(
      guardDb<void>(() async => throw StateError('Ana Silva, Rua Augusta')),
      throwsA(
        isA<DatabaseException>().having(
          (e) => e.detail,
          'detail',
          isNot(contains('Ana Silva')),
        ),
      ),
    );
    expect(
      guardDbStream(Stream<int>.error(StateError('Ana Silva'))),
      emitsError(isA<DatabaseException>()),
    );
  });

  test('the UNIQUE tracking constraint ignores letter case', () async {
    await insertParcel('p1');

    expect(
      guardDb(() => insertParcel('p2', tracking: 'pt1'), trackingNumber: 'pt1'),
      throwsA(isA<DuplicateTrackingNumberException>()),
    );
  });
}
