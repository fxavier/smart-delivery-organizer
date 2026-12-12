import 'package:drift/remote.dart' show DriftRemoteException;
import 'package:drift/native.dart';

import '../errors/app_exception.dart';

/// SQLITE_CONSTRAINT_UNIQUE extended result code.
const _sqliteConstraintUnique = 2067;

/// Runs [body] and translates driver failures into [AppException]s, so no
/// raw SqliteException crosses a repository boundary.
///
/// A UNIQUE violation on `parcels.tracking_number` (a concurrent writer won
/// the race past the explicit duplicate check) becomes
/// [DuplicateTrackingNumberException] for [trackingNumber].
Future<T> guardDb<T>(
  Future<T> Function() body, {
  String? trackingNumber,
}) async {
  try {
    return await body();
  } on AppException {
    rethrow;
  } on Exception catch (e) {
    throw translateDbError(e, trackingNumber: trackingNumber);
  }
}

/// Same translation for reactive queries.
Stream<T> guardDbStream<T>(Stream<T> stream) => stream.handleError(
  (Object e) => throw e is Exception ? translateDbError(e) : e,
);

AppException translateDbError(Exception e, {String? trackingNumber}) {
  if (e is AppException) return e;
  final cause = e is DriftRemoteException ? e.remoteCause : e;
  if (trackingNumber != null &&
      cause is SqliteException &&
      cause.extendedResultCode == _sqliteConstraintUnique &&
      cause.message.contains('parcels.tracking_number')) {
    return DuplicateTrackingNumberException(trackingNumber);
  }
  return DatabaseException(_safeDetail(cause));
}

/// Diagnostic text without SQL or bound parameters: those carry recipient
/// names and addresses (`SqliteException.toString()` includes both).
String _safeDetail(Object cause) => switch (cause) {
  SqliteException(
    :final extendedResultCode,
    :final operation,
    :final message,
  ) =>
    'sqlite $extendedResultCode${operation == null ? '' : ' ($operation)'}: '
        '$message',
  _ => cause.runtimeType.toString(),
};
