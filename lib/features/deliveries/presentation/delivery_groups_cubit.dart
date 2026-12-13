import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/utils/address_normalizer.dart';
import '../../parcels/domain/parcel.dart';
import '../../parcels/domain/parcel_repository.dart';
import '../domain/delivery_batch_repository.dart';
import '../domain/grouping/delivery_group.dart';
import '../domain/grouping/delivery_grouping_service.dart';
import 'active_batch_parcels.dart';

enum GroupsStatus { loading, noBatch, ready, failure }

class DeliveryGroupsState extends Equatable {
  const DeliveryGroupsState({
    this.status = GroupsStatus.loading,
    this.groups = const [],
    this.totalParcels = 0,
    this.query = '',
    this.statusFilter,
    this.errorMessage,
  });

  final GroupsStatus status;

  /// Areas (bairro → rua → prédio → piso) of the parcels that match
  /// [query] and [statusFilter].
  final List<AreaGroup> groups;

  /// Parcels in the active batch before filtering.
  final int totalParcels;
  final String query;
  final ParcelStatus? statusFilter;
  final String? errorMessage;

  @override
  List<Object?> get props => [
    status,
    groups,
    totalParcels,
    query,
    statusFilter,
    errorMessage,
  ];
}

/// Active batch parcels grouped Bairro → Rua → Prédio → Piso, with search.
class DeliveryGroupsCubit extends Cubit<DeliveryGroupsState> {
  DeliveryGroupsCubit({
    required DeliveryBatchRepository batches,
    required ParcelRepository parcels,
    required DeliveryGroupingService grouping,
  }) : _batches = batches,
       _parcelRepo = parcels,
       _grouping = grouping,
       super(const DeliveryGroupsState()) {
    _subscribe();
  }

  final DeliveryBatchRepository _batches;
  final ParcelRepository _parcelRepo;

  void _subscribe() {
    _source = ActiveBatchParcels(
      batches: _batches,
      parcels: _parcelRepo,
      onData: (batch, list) {
        _parcels = list;
        _hasBatch = batch != null;
        if (batch == null) {
          emit(const DeliveryGroupsState(status: GroupsStatus.noBatch));
        } else {
          _regroup(state.query, state.statusFilter);
        }
      },
      onError:
          (error) => emit(
            DeliveryGroupsState(
              status: GroupsStatus.failure,
              errorMessage:
                  error is AppException
                      ? error.message
                      : const DatabaseException().message,
            ),
          ),
    );
  }

  /// Drops the current source and subscribes again. The old source stops
  /// calling back as soon as cancel() is called, so its cleanup future is
  /// not awaited.
  void retry() {
    if (isClosed) return;
    unawaited(_source.cancel());
    _hasBatch = false;
    emit(const DeliveryGroupsState());
    _subscribe();
  }

  static const _n = AddressNormalizer();

  final DeliveryGroupingService _grouping;
  late ActiveBatchParcels _source;
  List<Parcel> _parcels = const [];
  bool _hasBatch = false;

  void search(String query) => _regroup(query, state.statusFilter);

  /// null shows every status.
  void filterStatus(ParcelStatus? status) => _regroup(state.query, status);

  void _regroup(String query, ParcelStatus? status) {
    if (!_hasBatch) return;
    final q = _n.text(query);
    bool matches(Parcel p) =>
        (status == null || p.status == status) &&
        (q.isEmpty ||
            _n.text(p.recipientName).contains(q) ||
            _n.text(p.trackingNumber ?? '').contains(q) ||
            _n.text(p.street).contains(q) ||
            _n.text(p.neighbourhood ?? '').contains(q));
    emit(
      DeliveryGroupsState(
        status: GroupsStatus.ready,
        groups: _grouping.groupByArea(
          _parcels.where(matches).toList(),
          batch: _parcels,
        ),
        totalParcels: _parcels.length,
        query: query,
        statusFilter: status,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _source.cancel();
    return super.close();
  }
}
