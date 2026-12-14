import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_delivery_organizer/app/seed.dart';
import 'package:smart_delivery_organizer/core/database/app_database.dart';
import 'package:smart_delivery_organizer/features/buildings/data/building_repository_impl.dart';
import 'package:smart_delivery_organizer/features/deliveries/data/delivery_batch_repository_impl.dart';
import 'package:smart_delivery_organizer/features/parcels/data/parcel_repository_impl.dart';

void main() {
  test('seeds an empty database once, with today active', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final batches = DeliveryBatchRepositoryImpl(db);
    final parcels = ParcelRepositoryImpl(db);

    await seedMockData(batches, parcels, today: DateTime(2026, 12, 14));
    await seedMockData(batches, parcels); // no-op: already seeded

    expect(await batches.watchAll().first, hasLength(4));
    final active = (await batches.watchActive().first)!;
    expect(active.name, 'Entregas de hoje');
    expect(await parcels.watchByBatch(active.id).first, hasLength(160));
    final buildings =
        await BuildingRepositoryImpl(db).watchByBatch(active.id).first;
    expect(buildings.length, lessThan(160)); // parcels share buildings
  });
}
