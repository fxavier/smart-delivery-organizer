import 'package:drift/drift.dart';

import '../../../features/parcels/domain/parcel.dart';
import 'buildings.dart';
import 'delivery_batches.dart';

/// One physical package. `tracking_number` is UNIQUE (case-insensitive) but
/// nullable (SQLite allows many NULLs). `status` is stored as the enum name.
@DataClassName('ParcelRow')
@TableIndex(name: 'parcels_batch_id_idx', columns: {#batchId})
@TableIndex(name: 'parcels_building_id_idx', columns: {#buildingId})
class Parcels extends Table {
  TextColumn get id => text()();

  /// Case-insensitive: 'pt123' and 'PT123' are the same parcel, both for
  /// the UNIQUE constraint and for `=` comparisons on this column.
  TextColumn get trackingNumber =>
      text().nullable().customConstraint('UNIQUE COLLATE NOCASE')();
  TextColumn get barcodeFormat => text().nullable()();
  TextColumn get recipientName => text()();
  TextColumn get street => text()();
  TextColumn get buildingNumber => text()();
  TextColumn get postalCode => text()();
  TextColumn get city => text()();
  TextColumn get floor => text().nullable()();
  TextColumn get apartment => text().nullable()();
  TextColumn get entrance => text().nullable()();
  TextColumn get neighbourhood => text().nullable()(); // schema v2
  TextColumn get status => textEnum<ParcelStatus>()();
  DateTimeColumn get scannedAt => dateTime()();
  BoolColumn get requiresReview =>
      boolean().withDefault(const Constant(false))();
  TextColumn get batchId =>
      text().references(DeliveryBatches, #id, onDelete: KeyAction.cascade)();
  TextColumn get buildingId =>
      text().nullable().references(
        Buildings,
        #id,
        onDelete: KeyAction.setNull,
      )();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
