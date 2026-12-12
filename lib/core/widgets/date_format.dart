import 'package:intl/intl.dart';

/// dd/MM/yyyy — numeric, so no locale data initialisation is needed.
String formatDate(DateTime date) => DateFormat('dd/MM/yyyy').format(date);

/// dd/MM/yyyy HH:mm.
String formatDateTime(DateTime date) =>
    DateFormat('dd/MM/yyyy HH:mm').format(date);
