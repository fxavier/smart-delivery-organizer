import '../../../core/database/app_database.dart';
import '../../../core/database/db_guard.dart';
import '../domain/building.dart';
import '../domain/building_repository.dart';

class BuildingRepositoryImpl implements BuildingRepository {
  BuildingRepositoryImpl(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Building>> watchByBatch(String batchId) =>
      throw UnimplementedError();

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
