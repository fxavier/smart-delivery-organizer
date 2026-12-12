import 'package:intl/intl.dart';

/// dd/MM/yyyy — numeric, so no locale data initialisation is needed.
String formatDate(DateTime date) => DateFormat('dd/MM/yyyy').format(date);
