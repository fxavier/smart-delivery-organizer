import 'package:drift/drift.dart';

/// Stores a calendar day as 'yyyy-MM-dd' TEXT.
///
/// Writing uses the DateTime's own year/month/day fields (UTC fields for a
/// UTC value), never converting time zones; the time of day is dropped.
/// Reading yields local midnight of that day, so the day never shifts when
/// the phone changes time zone.
class CalendarDayConverter extends TypeConverter<DateTime, String> {
  const CalendarDayConverter();

  @override
  DateTime fromSql(String fromDb) {
    final [y, m, d] = fromDb.split('-').map(int.parse).toList();
    return DateTime(y, m, d);
  }

  @override
  String toSql(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}
