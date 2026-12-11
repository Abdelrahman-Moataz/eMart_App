import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

/// Dates and times in the app's language.
///
/// intl's Arabic data is loaded once in main(). Every helper here falls back to
/// the English pattern rather than throwing if it is not, and every one of them
/// accepts whatever the database actually stored: a Timestamp, a DateTime, an
/// ISO string, or epoch milliseconds. A date the app cannot read shows as
/// nothing instead of crashing the screen it is on.

String _locale() {
  final String? code = Get.locale?.languageCode;
  return (code == null || code.isEmpty) ? 'en' : code;
}

/// A DateTime from a stored value, or null when there is nothing usable.
DateTime? asDateTime(dynamic raw) {
  if (raw == null) return null;
  if (raw is DateTime) return raw;
  if (raw is Timestamp) return raw.toDate();
  if (raw is int) return DateTime.fromMillisecondsSinceEpoch(raw);
  if (raw is String) return DateTime.tryParse(raw);
  try {
    final dynamic converted = raw.toDate();
    if (converted is DateTime) return converted;
  } catch (_) {
    // Not a timestamp: fall through to null.
  }
  return null;
}

String _format(DateTime d, String pattern) {
  try {
    return DateFormat(pattern, _locale()).format(d);
  } catch (_) {
    return DateFormat(pattern).format(d);
  }
}

/// 11 ديسمبر 2026 / Dec 11, 2026
String formatDate(dynamic raw) {
  final DateTime? d = asDateTime(raw);
  if (d == null) return '';
  return _locale() == 'ar'
      ? '${d.day} ${_format(d, 'MMMM')} ${d.year}'
      : _format(d, 'MMM d, y');
}

/// الجمعة، 11 ديسمبر 2026 / Fri, Dec 11, 2026
String formatLongDate(dynamic raw) {
  final DateTime? d = asDateTime(raw);
  if (d == null) return '';
  return _locale() == 'ar'
      ? '${_format(d, 'EEEE')}، ${d.day} ${_format(d, 'MMMM')} ${d.year}'
      : _format(d, 'EEE, MMM d, y');
}

/// 3:45 م / 3:45 PM
String formatTime(dynamic raw) {
  final DateTime? d = asDateTime(raw);
  if (d == null) return '';
  final int hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final String minute = d.minute.toString().padLeft(2, '0');
  if (_locale() == 'ar') {
    return '$hour:$minute ${d.hour < 12 ? 'ص' : 'م'}';
  }
  return '$hour:$minute ${d.hour < 12 ? 'AM' : 'PM'}';
}

/// A short weekday for a chart label: ج / Fri
String formatWeekdayShort(dynamic raw) {
  final DateTime? d = asDateTime(raw);
  if (d == null) return '';
  return _locale() == 'ar' ? _format(d, 'EEEEE') : _format(d, 'E');
}
