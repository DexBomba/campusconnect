// lib/core/utils/date_formatter.dart
import 'package:intl/intl.dart';

class DateFormatter {
  DateFormatter._();

  static final DateFormat _dateOnlyFormat = DateFormat('yyyy-MM-dd');
  static final DateFormat _displayFormat = DateFormat('MMM dd, yyyy');

  static String formatDate(DateTime dateTime) => _dateOnlyFormat.format(dateTime);
  static String formatDisplay(DateTime dateTime) => _displayFormat.format(dateTime);
}

