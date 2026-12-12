import 'parcel.dart';

/// Persistence port for parcels. Implementations throw [AppException]
/// subtypes (see core/errors) — never raw driver exceptions.
abstract interface class ParcelRepository {
  /// Reactive list of parcels in a batch (unsorted; grouping sorts).
  Stream<List<Parcel>> watchByBatch(String batchId);

  Future<Parcel?> getById(String id);

  Future<Parcel?> findByTrackingNumber(String trackingNumber);

  /// Saves a confirmed parcel and links/creates its building in ONE
  /// transaction. Throws [DuplicateTrackingNumberException] when the
  /// tracking number already exists (in any batch).
  Future<Parcel> create(ParcelDraft draft, {required String batchId});

  /// Replaces the editable fields and re-resolves the building, in one
  /// transaction. Status, batch and scannedAt are preserved.
  Future<Parcel> updateDetails(String id, ParcelDraft draft);

  Future<void> updateStatus(String id, ParcelStatus status);

  /// Manual building reassignment; null detaches the parcel from any building.
  Future<void> reassignBuilding(String parcelId, String? buildingId);
}
