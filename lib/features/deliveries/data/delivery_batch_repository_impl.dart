import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/db_guard.dart';
import '../../../core/errors/app_exception.dart';
import '../domain/delivery_batch.dart';
import '../domain/delivery_batch_repository.dart';

class DeliveryBatchRepositoryImpl implements DeliveryBatchRepository {
  DeliveryBatchRepositoryImpl(
    this._db, {
    DateTime Function() clock = DateTime.now,
    String Function()? newId,
  }) : _clock = clock,
       _newId = newId ?? const Uuid().v4;

  final AppDatabase _db;
  final DateTime Function() _clock;
  final String Function() _newId;

  static const _activeKey = AppSettings.activeBatchKey;

  @override
  Stream<List<DeliveryBatch>> watchAll() {
    final query = _newestFirst();
    return guardDbStream(
      query.watch().map((rows) => rows.map(_toDomain).toList()),
    );
  }

  @override
  Future<DeliveryBatch> create({
    required String name,
    required DateTime deliveryDate,
  }) => guardDb(
    () => _db.transaction(() async {
      final id = _newId();
      await _db
          .into(_db.deliveryBatches)
          .insert(
            DeliveryBatchesCompanion.insert(
              id: id,
              name: name,
              deliveryDate: deliveryDate,
              createdAt: _clock(),
            ),
          );
      if (await _activeId() == null) await _writeActive(id);
      return _toDomain(await _batchRow(id).getSingle());
    }),
  );

  @override
  Stream<DeliveryBatch?> watchActive() {
    final b = _db.deliveryBatches;
    final s = _db.appSettings;
    final query = _db.select(b).join([
      innerJoin(s, s.key.equals(_activeKey) & s.value.equalsExp(b.id)),
    ]);
    return guardDbStream(
      query.watchSingleOrNull().map(
        (row) => row == null ? null : _toDomain(row.readTable(b)),
      ),
    );
  }

  @override
  Future<void> setActive(String batchId) => guardDb(
    () => _db.transaction(() async {
      if (await _batchRow(batchId).getSingleOrNull() == null) {
        throw const NotFoundException('lote');
      }
      await _writeActive(batchId);
    }),
  );

  @override
  Future<void> delete(String batchId) => guardDb(
    () => _db.transaction(() async {
      // Parcels go with the batch through ON DELETE CASCADE.
      await (_db.delete(_db.deliveryBatches)
        ..where((b) => b.id.equals(batchId))).go();
      final p = _db.parcels;
      final referenced =
          _db.selectOnly(p)
            ..addColumns([p.buildingId])
            ..where(p.buildingId.isNotNull());
      await (_db.delete(_db.buildings)
        ..where((b) => b.id.isNotInQuery(referenced))).go();
      if (await _activeId() == null) await _promoteNewest();
    }),
  );

  SimpleSelectStatement<$DeliveryBatchesTable, DeliveryBatchRow> _batchRow(
    String id,
  ) => _db.select(_db.deliveryBatches)..where((b) => b.id.equals(id));

  /// The active batch id, or null when unset or pointing at a batch that
  /// no longer exists (a dangling id never counts as active).
  Future<String?> _activeId() async {
    final s = _db.appSettings;
    final b = _db.deliveryBatches;
    final row =
        await (_db.selectOnly(s)
              ..addColumns([b.id])
              ..join([innerJoin(b, b.id.equalsExp(s.value), useColumns: false)])
              ..where(s.key.equals(_activeKey)))
            .getSingleOrNull();
    return row?.read(b.id);
  }

  /// Makes the most recently created batch active, or clears the setting
  /// when no batch is left.
  Future<void> _promoteNewest() async {
    final newest = await (_newestFirst()..limit(1)).getSingleOrNull();
    if (newest != null) return _writeActive(newest.id);
    await (_db.delete(_db.appSettings)
      ..where((s) => s.key.equals(_activeKey))).go();
  }

  SimpleSelectStatement<$DeliveryBatchesTable, DeliveryBatchRow>
  _newestFirst() => _db.select(_db.deliveryBatches)..orderBy([
    (b) => OrderingTerm.desc(b.createdAt),
    (b) => OrderingTerm.desc(b.rowId),
  ]);

  Future<void> _writeActive(String id) => _db
      .into(_db.appSettings)
      .insertOnConflictUpdate(
        AppSettingsCompanion.insert(key: _activeKey, value: id),
      );

  static DeliveryBatch _toDomain(DeliveryBatchRow r) => DeliveryBatch(
    id: r.id,
    name: r.name,
    deliveryDate: r.deliveryDate,
    createdAt: r.createdAt,
  );
}
