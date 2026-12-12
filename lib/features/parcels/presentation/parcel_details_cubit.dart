import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/app_exception.dart';
import '../../buildings/domain/building.dart';
import '../../buildings/domain/building_repository.dart';
import '../domain/parcel.dart';
import '../domain/parcel_repository.dart';

/// Status changes offered for a parcel in [current] status. Going back to
/// pending is only possible from delivered or failed (undo a mistake).
List<ParcelStatus> allowedStatusChanges(ParcelStatus current) =>
    switch (current) {
      ParcelStatus.pending => const [
        ParcelStatus.outForDelivery,
        ParcelStatus.delivered,
        ParcelStatus.failed,
        ParcelStatus.returned,
      ],
      ParcelStatus.outForDelivery => const [
        ParcelStatus.delivered,
        ParcelStatus.failed,
        ParcelStatus.returned,
      ],
      ParcelStatus.delivered => const [ParcelStatus.pending],
      ParcelStatus.failed => const [
        ParcelStatus.pending,
        ParcelStatus.outForDelivery,
        ParcelStatus.returned,
      ],
      ParcelStatus.returned => const [],
    };

class ParcelDetailsState extends Equatable {
  const ParcelDetailsState({
    this.parcel,
    this.loading = false,
    this.busy = false,
    this.error,
  });

  /// Null while loading or when the parcel does not exist.
  final Parcel? parcel;
  final bool loading;

  /// An action is running; buttons are disabled.
  final bool busy;
  final AppException? error;

  @override
  List<Object?> get props => [parcel, loading, busy, error];
}

class ParcelDetailsCubit extends Cubit<ParcelDetailsState> {
  ParcelDetailsCubit({
    required this.parcelId,
    required ParcelRepository parcels,
    required BuildingRepository buildings,
  }) : _parcels = parcels,
       _buildings = buildings,
       super(const ParcelDetailsState(loading: true));

  final String parcelId;
  final ParcelRepository _parcels;
  final BuildingRepository _buildings;

  Future<void> load() => _run(() async {});

  Future<void> updateStatus(ParcelStatus status) async {
    final current = state.parcel;
    if (current == null ||
        !allowedStatusChanges(current.status).contains(status)) {
      return;
    }
    await _run(() => _parcels.updateStatus(parcelId, status));
  }

  /// null detaches the parcel from any building.
  Future<void> reassignBuilding(String? buildingId) =>
      _run(() => _parcels.reassignBuilding(parcelId, buildingId));

  /// Candidate buildings for manual reassignment.
  Future<List<Building>> buildings() => _buildings.getAll();

  Future<void> _run(Future<void> Function() action) async {
    if (state.parcel != null) {
      emit(ParcelDetailsState(parcel: state.parcel, busy: true));
    }
    try {
      await action();
      final parcel = await _parcels.getById(parcelId);
      emit(
        parcel == null
            ? const ParcelDetailsState(error: NotFoundException('encomenda'))
            : ParcelDetailsState(parcel: parcel),
      );
    } on AppException catch (e) {
      emit(ParcelDetailsState(parcel: state.parcel, error: e));
    } catch (e) {
      emit(
        ParcelDetailsState(
          parcel: state.parcel,
          error: DatabaseException('$e'),
        ),
      );
    }
  }
}
