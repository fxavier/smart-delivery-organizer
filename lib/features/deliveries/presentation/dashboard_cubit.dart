import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/app_exception.dart';
import '../../parcels/domain/parcel.dart';
import '../../parcels/domain/parcel_repository.dart';
import '../domain/delivery_batch.dart';
import '../domain/delivery_batch_repository.dart';

/// Totals for the active batch.
class DashboardSummary extends Equatable {
  const DashboardSummary({
    required this.parcels,
    required this.buildings,
    required this.unmatched,
    required this.pending,
    required this.delivered,
    required this.requiresReview,
  });

  factory DashboardSummary.of(List<Parcel> list) {
    bool isOpen(Parcel p) =>
        p.status == ParcelStatus.pending ||
        p.status == ParcelStatus.outForDelivery;
    return DashboardSummary(
      parcels: list.length,
      buildings: list.map((p) => p.buildingId).nonNulls.toSet().length,
      unmatched: list.where((p) => p.buildingId == null).length,
      pending: list.where(isOpen).length,
      delivered: list.where((p) => p.status == ParcelStatus.delivered).length,
      requiresReview: list.where((p) => p.requiresReview).length,
    );
  }

  final int parcels;

  /// Distinct matched buildings.
  final int buildings;

  /// Parcels without a building (incomplete address).
  final int unmatched;

  /// Not yet delivered: pending or out for delivery.
  final int pending;
  final int delivered;
  final int requiresReview;

  @override
  List<Object?> get props => [
    parcels,
    buildings,
    unmatched,
    pending,
    delivered,
    requiresReview,
  ];
}

sealed class DashboardState extends Equatable {
  const DashboardState();
  @override
  List<Object?> get props => [];
}

class DashboardLoading extends DashboardState {
  const DashboardLoading();
}

class DashboardNoBatch extends DashboardState {
  const DashboardNoBatch();
}

class DashboardReady extends DashboardState {
  const DashboardReady({required this.batch, required this.summary});
  final DeliveryBatch batch;
  final DashboardSummary summary;
  @override
  List<Object?> get props => [batch, summary];
}

class DashboardFailure extends DashboardState {
  const DashboardFailure(this.message);
  final String message;
  @override
  List<Object?> get props => [message];
}

/// Follows the active batch and its parcels; one subscription per source.
class DashboardCubit extends Cubit<DashboardState> {
  DashboardCubit({
    required DeliveryBatchRepository batches,
    required ParcelRepository parcels,
  }) : _parcels = parcels,
       super(const DashboardLoading()) {
    _batchSub = batches.watchActive().listen(_onBatch, onError: _onError);
  }

  final ParcelRepository _parcels;
  late final StreamSubscription<DeliveryBatch?> _batchSub;
  StreamSubscription<List<Parcel>>? _parcelSub;

  void _onBatch(DeliveryBatch? batch) {
    unawaited(_parcelSub?.cancel());
    _parcelSub = null;
    if (batch == null) {
      emit(const DashboardNoBatch());
      return;
    }
    _parcelSub = _parcels
        .watchByBatch(batch.id)
        .listen(
          (list) => emit(
            DashboardReady(batch: batch, summary: DashboardSummary.of(list)),
          ),
          onError: _onError,
        );
  }

  void _onError(Object error) => emit(
    DashboardFailure(
      error is AppException ? error.message : const DatabaseException().message,
    ),
  );

  @override
  Future<void> close() async {
    await _batchSub.cancel();
    await _parcelSub?.cancel();
    return super.close();
  }
}
