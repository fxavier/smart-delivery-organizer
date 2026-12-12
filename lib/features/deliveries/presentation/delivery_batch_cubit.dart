import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/widgets/date_format.dart';
import '../domain/delivery_batch.dart';
import '../domain/delivery_batch_repository.dart';

/// 'Entregas dd/MM/yyyy'.
String defaultBatchName(DateTime date) => 'Entregas ${formatDate(date)}';

class DeliveryBatchState extends Equatable {
  const DeliveryBatchState({
    this.loading = true,
    this.batches = const [],
    this.activeId,
    this.error,
  });

  final bool loading;

  /// Newest first.
  final List<DeliveryBatch> batches;
  final String? activeId;
  final AppException? error;

  DeliveryBatchState copyWith({
    bool? loading,
    List<DeliveryBatch>? batches,
    String? Function()? activeId,
    AppException? error,
  }) => DeliveryBatchState(
    loading: loading ?? this.loading,
    batches: batches ?? this.batches,
    activeId: activeId != null ? activeId() : this.activeId,
    error: error,
  );

  @override
  List<Object?> get props => [loading, batches, activeId, error];
}

/// Batch history: create, switch active, delete (deletes its parcels).
class DeliveryBatchCubit extends Cubit<DeliveryBatchState> {
  DeliveryBatchCubit(this._batches) : super(const DeliveryBatchState()) {
    _subs = [
      _batches.watchAll().listen(
        (list) => emit(state.copyWith(loading: false, batches: list)),
        onError: _fail,
      ),
      _batches.watchActive().listen(
        (b) => emit(state.copyWith(activeId: () => b?.id)),
        onError: _fail,
      ),
    ];
  }

  final DeliveryBatchRepository _batches;
  late final List<StreamSubscription<Object?>> _subs;

  /// Creates a batch and makes it the active one.
  Future<void> create({required String name, required DateTime deliveryDate}) =>
      _run(() async {
        final trimmed = name.trim();
        final created = await _batches.create(
          name: trimmed.isEmpty ? defaultBatchName(deliveryDate) : trimmed,
          deliveryDate: deliveryDate,
        );
        await _batches.setActive(created.id);
      });

  Future<void> setActive(String id) => _run(() => _batches.setActive(id));

  /// Deletes the batch and all its parcels.
  Future<void> delete(String id) => _run(() => _batches.delete(id));

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      _fail(e);
    }
  }

  void _fail(Object e) {
    if (isClosed) return;
    emit(
      state.copyWith(
        loading: false,
        error:
            e is AppException ? e : DatabaseException(e.runtimeType.toString()),
      ),
    );
  }

  @override
  Future<void> close() async {
    for (final s in _subs) {
      await s.cancel();
    }
    return super.close();
  }
}
