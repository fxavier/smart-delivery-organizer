import 'delivery_batch.dart';

abstract interface class DeliveryBatchRepository {
  /// Newest first.
  Stream<List<DeliveryBatch>> watchAll();

  Future<DeliveryBatch> create({
    required String name,
    required DateTime deliveryDate,
  });

  /// The batch the courier is working on; null when none exists yet.
  Stream<DeliveryBatch?> watchActive();

  Future<void> setActive(String batchId);

  /// Deletes a batch and all its parcels (privacy retention policy).
  /// Buildings no longer referenced by any parcel are removed too.
  Future<void> delete(String batchId);
}
