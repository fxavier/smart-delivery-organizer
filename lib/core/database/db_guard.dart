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
  } on Exception catch (e, st) {
    Error.throwWithStackTrace(
      translateDbError(e, trackingNumber: trackingNumber),
      st,
    );
  } on Error catch (e, st) {
    // e.g. StateError from drift on a closed database: still a storage
    // failure for the courier. Only the type is kept (messages may hold data);
    // the original stack trace is kept so programming bugs stay diagnosable.
    Error.throwWithStackTrace(DatabaseException(e.runtimeType.toString()), st);
  }
}

/// Same translation for reactive queries.
Stream<T> guardDbStream<T>(Stream<T> stream) => stream.handleError(
  (Object e) =>
      throw switch (e) {
        Exception() => translateDbError(e),
        _ => DatabaseException(e.runtimeType.toString()),
      },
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
