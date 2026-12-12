import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/app_exception.dart';
import '../../buildings/domain/building.dart';
import '../../buildings/domain/building_repository.dart';
import '../domain/parcel.dart';
import '../domain/parcel_repository.dart';
import '../domain/parcel_status_rules.dart';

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
    if (current == null || !canChangeStatus(current.status, status)) {
      return;
    }
    await _run(() => _parcels.updateStatus(parcelId, status));
  }

  /// null detaches the parcel from any building.
  Future<void> reassignBuilding(String? buildingId) =>
      _run(() => _parcels.reassignBuilding(parcelId, buildingId));

  /// Candidate buildings for manual reassignment.
  Future<List<Building>> buildings() => _buildings.getAll();

  /// Runs [action], then reloads the parcel. Never emits once closed.
  Future<void> _run(Future<void> Function() action) async {
    if (state.parcel != null) {
      emit(ParcelDetailsState(parcel: state.parcel, busy: true));
    }
    ParcelDetailsState next;
    try {
      await action();
      final parcel = await _parcels.getById(parcelId);
      next =
          parcel == null
              ? const ParcelDetailsState(error: NotFoundException('encomenda'))
              : ParcelDetailsState(parcel: parcel);
    } on AppException catch (e) {
      next = ParcelDetailsState(parcel: state.parcel, error: e);
    } catch (e) {
      next = ParcelDetailsState(
        parcel: state.parcel,
        error: DatabaseException(e.runtimeType.toString()),
      );
    }
    if (!isClosed) emit(next);
  }
}
