import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/db_guard.dart';
import '../../../core/errors/app_exception.dart';
import '../../buildings/domain/building_matcher.dart';
import '../domain/parcel.dart';
import '../domain/parcel_repository.dart';
import '../domain/parcel_status_rules.dart';

class ParcelRepositoryImpl implements ParcelRepository {
  ParcelRepositoryImpl(
    this._db, {
    BuildingMatcher matcher = const BuildingMatcher(),
    DateTime Function() clock = DateTime.now,
    String Function()? newId,
  }) : _matcher = matcher,
       _clock = clock,
       _newId = newId ?? const Uuid().v4;

  final AppDatabase _db;
  final BuildingMatcher _matcher;
  final DateTime Function() _clock;
  final String Function() _newId;

  @override
  Stream<List<Parcel>> watchByBatch(String batchId) {
    final query = _db.select(_db.parcels)
      ..where((p) => p.batchId.equals(batchId));
    return guardDbStream(
      query.watch().map((rows) => rows.map(_toDomain).toList()),
    );
  }

  @override
  Future<Parcel?> getById(String id) =>
      guardDb(() async => _toDomainOrNull(await _byId(id).getSingleOrNull()));

  @override
  Future<Parcel?> findByTrackingNumber(String trackingNumber) {
    final tracking = _cleanTracking(trackingNumber);
    if (tracking == null) return Future.value();
    return guardDb(() async {
      final row =
          await (_db.select(
            _db.parcels,
          )..where((p) => p.trackingNumber.equals(tracking))).getSingleOrNull();
      return _toDomainOrNull(row);
    });
  }

  @override
  Future<Parcel> create(ParcelDraft draft, {required String batchId}) {
    final tracking = _cleanTracking(draft.trackingNumber);
    return guardDb(
      trackingNumber: tracking,
      () => _db.transaction(() async {
        await _rejectDuplicate(tracking);
        final id = _newId();
        await _db
            .into(_db.parcels)
            .insert(
              ParcelsCompanion.insert(
                id: id,
                trackingNumber: Value(tracking),
                barcodeFormat: Value(draft.barcodeFormat),
                recipientName: draft.recipientName,
                street: draft.street,
                buildingNumber: draft.buildingNumber,
                postalCode: draft.postalCode,
                city: draft.city,
                floor: Value(draft.floor),
                apartment: Value(draft.apartment),
                entrance: Value(draft.entrance),
                neighbourhood: Value(draft.neighbourhood),
                status: ParcelStatus.pending,
                scannedAt: _clock(),
                requiresReview: Value(draft.requiresReview),
                batchId: batchId,
                buildingId: Value(await _resolveBuilding(draft)),
              ),
            );
        return _toDomain(await _byId(id).getSingle());
      }),
    );
  }

  @override
  Future<Parcel> updateDetails(String id, ParcelDraft draft) {
    final tracking = _cleanTracking(draft.trackingNumber);
    return guardDb(
      trackingNumber: tracking,
      () => _db.transaction(() async {
        await _requireParcel(id);
        await _rejectDuplicate(tracking, exceptId: id);
        await (_db.update(_db.parcels)..where((p) => p.id.equals(id))).write(
          ParcelsCompanion(
            trackingNumber: Value(tracking),
            barcodeFormat: Value(draft.barcodeFormat),
            recipientName: Value(draft.recipientName),
            street: Value(draft.street),
            buildingNumber: Value(draft.buildingNumber),
            postalCode: Value(draft.postalCode),
            city: Value(draft.city),
            floor: Value(draft.floor),
            apartment: Value(draft.apartment),
            entrance: Value(draft.entrance),
            neighbourhood: Value(draft.neighbourhood),
            requiresReview: Value(draft.requiresReview),
            buildingId: Value(await _resolveBuilding(draft)),
          ),
        );
        return _toDomain(await _byId(id).getSingle());
      }),
    );
  }

  @override
  Future<void> updateStatus(String id, ParcelStatus status) => guardDb(
    () => _db.transaction(() async {
      final current = await _byId(id).getSingleOrNull();
      if (current == null) throw const NotFoundException('encomenda');
      if (current.status == status) return; // idempotent
      if (!canChangeStatus(current.status, status)) {
        throw const InvalidStatusChangeException();
      }
      await _updateOne(id, ParcelsCompanion(status: Value(status)));
    }),
  );

  @override
  Future<void> reassignBuilding(String parcelId, String? buildingId) => guardDb(
    () => _db.transaction(() async {
      if (buildingId != null) {
        final building =
            await (_db.select(_db.buildings)
              ..where((b) => b.id.equals(buildingId))).getSingleOrNull();
        if (building == null) throw const NotFoundException('prédio');
      }
      await _updateOne(
        parcelId,
        ParcelsCompanion(buildingId: Value(buildingId)),
      );
    }),
  );

  /// Writes [changes] to one parcel; NotFoundException when it is absent.
  Future<void> _updateOne(String id, ParcelsCompanion changes) async {
    final count = await (_db.update(_db.parcels)
      ..where((p) => p.id.equals(id))).write(changes);
    if (count == 0) throw const NotFoundException('encomenda');
  }

  Future<void> _requireParcel(String id) async {
    if (await _byId(id).getSingleOrNull() == null) {
      throw const NotFoundException('encomenda');
    }
  }

  /// Trimmed tracking number; blank means "no barcode read".
  static String? _cleanTracking(String? raw) {
    final t = raw?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  /// Throws when another parcel (other than [exceptId]) owns [tracking].
  /// This check is the authority; the UNIQUE-violation translation in
  /// guardDb is only the backstop for a concurrent writer.
  Future<void> _rejectDuplicate(String? tracking, {String? exceptId}) async {
    if (tracking == null) return;
    final query = _db.select(_db.parcels)
      ..where((p) => p.trackingNumber.equals(tracking));
    if (exceptId != null) query.where((p) => p.id.equals(exceptId).not());
    if (await query.getSingleOrNull() != null) {
      throw DuplicateTrackingNumberException(tracking);
    }
  }

  /// Finds or creates the building for [draft]; null when the address is
  /// too incomplete to be matched safely. Must run inside a transaction.
  Future<String?> _resolveBuilding(ParcelDraft draft) async {
    final key = _matcher.keyFor(
      street: draft.street,
      buildingNumber: draft.buildingNumber,
      postalCode: draft.postalCode,
      city: draft.city,
      entrance: draft.entrance,
    );
    if (key == null) return null;
    final existing =
        await (_db.select(_db.buildings)
          ..where((b) => b.normalizedKey.equals(key))).getSingleOrNull();
    if (existing != null) return existing.id;
    final id = _newId();
    await _db
        .into(_db.buildings)
        .insert(
          BuildingsCompanion.insert(
            id: id,
            street: draft.street,
            buildingNumber: draft.buildingNumber,
            postalCode: draft.postalCode,
            city: draft.city,
            entrance: Value(draft.entrance),
            normalizedKey: key,
          ),
        );
    return id;
  }

  SimpleSelectStatement<$ParcelsTable, ParcelRow> _byId(String id) =>
      _db.select(_db.parcels)..where((p) => p.id.equals(id));

  static Parcel? _toDomainOrNull(ParcelRow? r) =>
      r == null ? null : _toDomain(r);

  static Parcel _toDomain(ParcelRow r) => Parcel(
    id: r.id,
    trackingNumber: r.trackingNumber,
    barcodeFormat: r.barcodeFormat,
    recipientName: r.recipientName,
    street: r.street,
    buildingNumber: r.buildingNumber,
    postalCode: r.postalCode,
    city: r.city,
    floor: r.floor,
    apartment: r.apartment,
    entrance: r.entrance,
    neighbourhood: r.neighbourhood,
    status: r.status,
    scannedAt: r.scannedAt,
    requiresReview: r.requiresReview,
    batchId: r.batchId,
    buildingId: r.buildingId,
  );
}
