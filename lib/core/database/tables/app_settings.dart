import 'package:drift/drift.dart';

/// Key/value settings. Holds the active batch id under [activeBatchKey].
@DataClassName('AppSettingRow')
class AppSettings extends Table {
  static const activeBatchKey = 'active_batch_id';

  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}
