import 'dart:async';

import '../../parcels/domain/parcel.dart';
import '../../parcels/domain/parcel_repository.dart';
import '../domain/delivery_batch.dart';
import '../domain/delivery_batch_repository.dart';

/// Follows the active batch and, for each one, its parcels; the parcel
/// subscription is replaced whenever the active batch changes.
/// [onData] receives `(null, [])` when no batch is active.
class ActiveBatchParcels {
  ActiveBatchParcels({
    required DeliveryBatchRepository batches,
    required ParcelRepository parcels,
    required void Function(DeliveryBatch? batch, List<Parcel> parcels) onData,
    required void Function(Object error) onError,
  }) {
    _batchSub = batches.watchActive().listen((batch) {
      unawaited(_parcelSub?.cancel());
      _parcelSub = null;
      if (batch == null) {
        onData(null, const []);
        return;
      }
      _parcelSub = parcels
          .watchByBatch(batch.id)
          .listen((list) => onData(batch, list), onError: onError);
    }, onError: onError);
  }

  late final StreamSubscription<DeliveryBatch?> _batchSub;
  StreamSubscription<List<Parcel>>? _parcelSub;

  Future<void> cancel() async {
    await _batchSub.cancel();
    await _parcelSub?.cancel();
  }
}
