import 'package:drift/drift.dart';

/// A daily delivery session. See `DeliveryBatch` (domain).
@DataClassName('DeliveryBatchRow')
class DeliveryBatches extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  DateTimeColumn get deliveryDate => dateTime()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
