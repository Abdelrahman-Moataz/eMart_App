// Dates, in both languages and from whatever the database actually stored.
//
// The seller's Orders tab went blank because one seeded order carries its date
// as an ISO string while the app expected a Timestamp: toDate() threw inside the
// list and nothing was drawn. Every date on both apps now goes through here.

import 'package:emart/services/dates.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';

/// Something that carries a date the way a database timestamp does.
class _Stamp {
  _Stamp(this.date);

  final DateTime date;

  DateTime toDate() => date;
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('ar', null);
  });

  setUp(() {
    Get.testMode = true;
    Get.locale = const Locale('ar');
  });

  tearDown(() {
    Get.locale = const Locale('en');
  });

  test('a date is read from a timestamp, a string, a DateTime or millis', () {
    final DateTime when = DateTime(2026, 12, 11, 15, 45);
    expect(asDateTime(_Stamp(when)), when);
    expect(asDateTime('2026-12-11T15:45:00'), when);
    expect(asDateTime(when), when);
    expect(asDateTime(when.millisecondsSinceEpoch), when);
    expect(asDateTime(null), isNull);
    expect(asDateTime('not a date'), isNull);
    expect(asDateTime(<String, dynamic>{}), isNull);
  });

  test('Arabic dates read the Arabic way, with the numbers the app uses', () {
    final DateTime when = DateTime(2026, 12, 11, 15, 45);
    expect(formatDate(when), '11 ديسمبر 2026');
    expect(formatLongDate(when), 'الجمعة، 11 ديسمبر 2026');
    expect(formatTime(when), '3:45 م');
    expect(formatTime(DateTime(2026, 12, 11, 9, 5)), '9:05 ص');
  });

  test('English dates read the English way', () {
    Get.locale = const Locale('en');
    final DateTime when = DateTime(2026, 12, 11, 15, 45);
    expect(formatDate(when), 'Dec 11, 2026');
    expect(formatLongDate(when), 'Fri, Dec 11, 2026');
    expect(formatTime(when), '3:45 PM');
    expect(formatTime(DateTime(2026, 12, 11, 0, 5)), '12:05 AM');
  });

  test('a stored string formats exactly like a timestamp', () {
    // The seeded order that broke the Orders tab.
    final String stored = '2026-12-10T16:09:29.421Z';
    expect(formatDate(stored), formatDate(asDateTime(stored)));
    expect(formatDate(stored), isNotEmpty);
  });

  test('a missing or unreadable date is empty, not an exception', () {
    expect(formatDate(null), '');
    expect(formatLongDate('nonsense'), '');
    expect(formatTime(<String, dynamic>{}), '');
    expect(formatWeekdayShort(null), '');
  });
}
