import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_delivery_organizer/core/database/app_database.dart';
import 'package:smart_delivery_organizer/features/buildings/data/building_repository_impl.dart';
import 'package:smart_delivery_organizer/features/deliveries/data/delivery_batch_repository_impl.dart';
import 'package:smart_delivery_organizer/features/parcels/data/parcel_repository_impl.dart';
import 'package:smart_delivery_organizer/features/parcels/domain/parcel.dart';

void main() {
  test(
    '500 parcels insert and stream back in one batch',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final parcels = ParcelRepositoryImpl(db);
      final batch = await DeliveryBatchRepositoryImpl(
        db,
      ).create(name: 'Dia cheio', deliveryDate: DateTime(2026, 3, 2));

      final full = expectLater(
        parcels.watchByBatch(batch.id).map((ps) => ps.length),
        emitsThrough(500),
      );
      final watch = Stopwatch()..start();
      for (var i = 0; i < 500; i++) {
        await parcels.create(
          ParcelDraft(
            trackingNumber: 'PT$i',
            recipientName: 'Cliente $i',
            street: 'Rua Augusta',
            buildingNumber: '${i % 50 + 1}',
            postalCode: '1100-053',
            city: 'Lisboa',
            floor: '${i % 8}',
          ),
          batchId: batch.id,
        );
      }
      await full;
      watch.stop();

      expect(await BuildingRepositoryImpl(db).getAll(), hasLength(50));
      expect(watch.elapsed, lessThan(const Duration(seconds: 20)));
    },
    timeout: const Timeout(Duration(seconds: 60)),
  );
}
