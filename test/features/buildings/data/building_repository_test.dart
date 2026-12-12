import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_delivery_organizer/core/database/app_database.dart';
import 'package:smart_delivery_organizer/features/buildings/data/building_repository_impl.dart';
import 'package:smart_delivery_organizer/features/deliveries/data/delivery_batch_repository_impl.dart';
import 'package:smart_delivery_organizer/features/parcels/data/parcel_repository_impl.dart';
import 'package:smart_delivery_organizer/features/parcels/domain/parcel.dart';

import '../../../core/database/test_clock.dart';

ParcelDraft draft(
  String tracking,
  String number, {
  String postalCode = '1100-053',
}) => ParcelDraft(
  trackingNumber: tracking,
  recipientName: 'Ana Silva',
  street: 'Rua Augusta',
  buildingNumber: number,
  postalCode: postalCode,
  city: 'Lisboa',
);

void main() {
  late AppDatabase db;
  late ParcelRepositoryImpl parcels;
  late BuildingRepositoryImpl buildings;
  late DeliveryBatchRepositoryImpl batches;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    final clock = TestClock();
    parcels = ParcelRepositoryImpl(db, clock: clock.now);
    batches = DeliveryBatchRepositoryImpl(db, clock: clock.now);
    buildings = BuildingRepositoryImpl(db);
  });
  tearDown(() => db.close());

  Future<String> newBatch(String name) async =>
      (await batches.create(name: name, deliveryDate: DateTime(2026, 3, 2))).id;

  test('lists only the buildings referenced by the batch parcels', () async {
    final today = await newBatch('Hoje');
    final tomorrow = await newBatch('Amanhã');
    await parcels.create(draft('A', '10'), batchId: today);
    await parcels.create(draft('B', '10'), batchId: today);
    await parcels.create(draft('C', '12'), batchId: today);
    await parcels.create(draft('D', '99'), batchId: tomorrow);
    await parcels.create(draft('E', '1', postalCode: ''), batchId: today);

    final inToday = await buildings.watchByBatch(today).first;

    expect(inToday.map((b) => b.buildingNumber), unorderedEquals(['10', '12']));
    expect(await buildings.getAll(), hasLength(3));
  });

  test('emits when a parcel brings a new building into the batch', () async {
    final today = await newBatch('Hoje');
    final emissions = expectLater(
      buildings.watchByBatch(today).map((bs) => bs.length),
      emitsInOrder([0, 1]),
    );

    await pumpEventQueue();
    await parcels.create(draft('A', '10'), batchId: today);
    await emissions;
  });

  test('emits when only a parcel row links an existing building', () async {
    final today = await newBatch('Hoje');
    final tomorrow = await newBatch('Amanhã');
    await parcels.create(draft('A', '10'), batchId: tomorrow);
    final emissions = expectLater(
      buildings.watchByBatch(today).map((bs) => bs.length),
      emitsInOrder([0, 1]),
    );

    await pumpEventQueue();
    await parcels.create(draft('B', '10'), batchId: today);
    await emissions;
  });
}
