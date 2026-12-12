import 'dart:async';

import '../../parcels/domain/parcel.dart';
import '../../parcels/domain/parcel_repository.dart';
import '../domain/delivery_batch.dart';
import '../domain/delivery_batch_repository.dart';

/// Follows the active batch and, for each one, its parcels; the parcel
/// subscription is replaced whenever the active batch changes.
/// [onData] receives `(null, [])` when no batch is active.
///
/// After [cancel] is called no callback fires again, even if an underlying
/// stream still delivers an event while its cancellation completes.
class ActiveBatchParcels {
  ActiveBatchParcels({
    required DeliveryBatchRepository batches,
    required ParcelRepository parcels,
    required void Function(DeliveryBatch? batch, List<Parcel> parcels) onData,
    required void Function(Object error) onError,
  }) : _parcels = parcels,
       _onData = onData,
       _onError = onError {
    _batchSub = batches.watchActive().listen(_onBatch, onError: _error);
  }

  final ParcelRepository _parcels;
  final void Function(DeliveryBatch? batch, List<Parcel> parcels) _onData;
  final void Function(Object error) _onError;
  late final StreamSubscription<DeliveryBatch?> _batchSub;
  StreamSubscription<List<Parcel>>? _parcelSub;

  /// Bumped on every batch change and on cancel; a callback from an older
  /// generation is ignored.
  int _generation = 0;
  bool _cancelled = false;

  void _onBatch(DeliveryBatch? batch) {
    if (_cancelled) return;
    final generation = ++_generation;
    unawaited(_parcelSub?.cancel());
    _parcelSub = null;
    if (batch == null) {
      _onData(null, const []);
      return;
    }
    _parcelSub = _parcels
        .watchByBatch(batch.id)
        .listen(
          (list) {
            if (generation == _generation) _onData(batch, list);
          },
          onError: (Object e) {
            if (generation == _generation) _error(e);
          },
        );
  }

  void _error(Object e) {
    if (!_cancelled) _onError(e);
  }

  /// Stops all callbacks immediately and cancels both subscriptions at
  /// once; the returned future completes when both cleanups finish.
  Future<void> cancel() {
    _cancelled = true;
    _generation++;
    return Future.wait([
      _batchSub.cancel(),
      if (_parcelSub case final sub?) sub.cancel(),
    ]);
  }
}
