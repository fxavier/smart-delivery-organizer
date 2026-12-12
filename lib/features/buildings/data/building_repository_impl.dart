import 'package:drift/drift.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/db_guard.dart';
import '../domain/building.dart';
import '../domain/building_repository.dart';

class BuildingRepositoryImpl implements BuildingRepository {
  BuildingRepositoryImpl(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Building>> watchByBatch(String batchId) {
    final p = _db.parcels;
    final inBatch =
        _db.selectOnly(p)
          ..addColumns([p.buildingId])
          ..where(p.batchId.equals(batchId) & p.buildingId.isNotNull());
    final query = _db.select(_db.buildings)
      ..where((b) => b.id.isInQuery(inBatch));
    return guardDbStream(
      query.watch().map((rows) => rows.map(toDomain).toList()),
    );
  }

  @override
  Future<List<Building>> getAll() => guardDb(() async {
    final rows = await _db.select(_db.buildings).get();
    return rows.map(toDomain).toList();
  });

  static Building toDomain(BuildingRow r) => Building(
    id: r.id,
    street: r.street,
    buildingNumber: r.buildingNumber,
    postalCode: r.postalCode,
    city: r.city,
    entrance: r.entrance,
    normalizedKey: r.normalizedKey,
  );
}
