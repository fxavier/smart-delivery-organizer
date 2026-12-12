import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/db_guard.dart';
import '../domain/scan_log.dart';
import '../domain/scan_log_repository.dart';

/// Audit trail of scan attempts. Stores no recipient or address data.
class ScanLogRepositoryImpl implements ScanLogRepository {
  ScanLogRepositoryImpl(
    this._db, {
    DateTime Function() clock = DateTime.now,
    String Function()? newId,
  }) : _clock = clock,
       _newId = newId ?? const Uuid().v4;

  final AppDatabase _db;
  final DateTime Function() _clock;
  final String Function() _newId;

  @override
  Future<void> add({
    String? trackingNumber,
    required ScanStatus status,
    String? errorMessage,
  }) {
    final tracking = trackingNumber?.trim();
    return guardDb(
      () => _db
          .into(_db.scanLogs)
          .insert(
            ScanLogsCompanion.insert(
              id: _newId(),
              trackingNumber: Value(
                tracking == null || tracking.isEmpty ? null : tracking,
              ),
              scannedAt: _clock(),
              scanStatus: status,
              errorMessage: Value(errorMessage),
            ),
          ),
    );
  }
}
