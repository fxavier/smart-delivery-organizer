import 'package:drift/drift.dart';

/// A delivery location, identified by its unique normalised building key.
@DataClassName('BuildingRow')
class Buildings extends Table {
  TextColumn get id => text()();
  TextColumn get street => text()();
  TextColumn get buildingNumber => text()();
  TextColumn get postalCode => text()();
  TextColumn get city => text()();
  TextColumn get entrance => text().nullable()();
  TextColumn get normalizedKey => text().unique()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
