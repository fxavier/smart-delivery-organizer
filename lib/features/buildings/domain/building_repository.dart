import 'building.dart';

abstract interface class BuildingRepository {
  /// Buildings referenced by at least one parcel of the batch.
  Stream<List<Building>> watchByBatch(String batchId);

  Future<List<Building>> getAll();
}
