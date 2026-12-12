import 'package:drift/drift.dart';

import '../../../features/scanning/domain/scan_log.dart';

/// Audit row per scan attempt. Deliberately holds no address data.
@DataClassName('ScanLogRow')
class ScanLogs extends Table {
  TextColumn get id => text()();
  TextColumn get trackingNumber => text().nullable()();
  DateTimeColumn get scannedAt => dateTime()();
  TextColumn get scanStatus => textEnum<ScanStatus>()();
  TextColumn get errorMessage => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
