import 'package:drift/drift.dart';

import 'calendar_day_converter.dart';

/// A daily delivery session. See `DeliveryBatch` (domain).
@DataClassName('DeliveryBatchRow')
class DeliveryBatches extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();

  /// Calendar day, 'yyyy-MM-dd' (see [CalendarDayConverter]).
  TextColumn get deliveryDate => text().map(const CalendarDayConverter())();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
