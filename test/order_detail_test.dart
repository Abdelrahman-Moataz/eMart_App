// The order detail screen renders whatever the database actually holds.
//
// Every case here is a document shape that exists in the shop: a complete
// order, one with no date, one whose date is text, one with no status flags,
// one with an empty item list, and items with missing fields. The screen used
// to read fields directly and threw "field does not exist within the
// DocumentSnapshotPlatform" on the first missing one.

import 'package:emart/l10n/tr.dart';
import 'package:emart/views/order_screen/orders_details.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

/// A document that behaves like QueryDocumentSnapshot: fields come back
/// through data(), and reading a missing one by key throws exactly as the real
/// snapshot does.
class _Snapshot {
  _Snapshot(this.fields);

  final Map<String, dynamic> fields;

  Map<String, dynamic> data() => fields;

  dynamic operator [](String key) {
    if (!fields.containsKey(key)) {
      throw StateError(
          'Bad state: field does not exist within the DocumentSnapshotPlatform');
    }
    return fields[key];
  }
}

Widget _app(dynamic data) => GetMaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: OrdersDetails(data: data),
    );

Future<void> _pump(WidgetTester tester, dynamic data) async {
  // The order timeline runs a short one-shot animation when it appears. Clear
  // the previous test's tree first so no ticker from it is still alive when
  // this test's clock starts at zero.
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
  Get.updateLocale(const Locale('ar'));
  tester.binding.window.physicalSizeTestValue = const Size(1200, 4800);
  tester.binding.window.devicePixelRatioTestValue = 3.0;
  addTearDown(tester.binding.window.clearPhysicalSizeTestValue);
  addTearDown(tester.binding.window.clearDevicePixelRatioTestValue);
  await tester.pumpWidget(_app(data));
  await tester.pumpAndSettle();
}

void main() {
  tearDown(Get.reset);

  testWidgets('a complete order draws every line', (WidgetTester tester) async {
    await _pump(
      tester,
      _Snapshot(<String, dynamic>{
        'order_code': 'SD-261200',
        'order_date': DateTime(2026, 12, 13, 10),
        'total_amount': 2450,
        'order_placed': true,
        'order_delivered': true,
        'shipping_method': 'Express',
        'payment_method': 'Cash on Delivery',
        'payment_status': 'Paid',
        'order_by_name': 'Nour Hassan',
        'order_by_address': '12 Nile Street',
        'order_by_city': 'Cairo',
        'orders': <dynamic>[
          <String, dynamic>{'title': 'Wireless earbuds', 'qty': 2, 'tPrice': 1299},
          <String, dynamic>{'title': 'Over-ear headphones', 'qty': 1, 'tPrice': 2400},
        ],
      }),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('SD-261200'), findsOneWidget);
    expect(find.text('2,450 ج.م'), findsOneWidget);
    expect(find.textContaining('ديسمبر'), findsWidgets);
    expect(find.text('Nour Hassan'), findsOneWidget);
    expect(find.text('Wireless earbuds'), findsOneWidget);
    expect(find.text('2x'), findsOneWidget);
  });

  testWidgets('an order with no date says so', (WidgetTester tester) async {
    await _pump(
      tester,
      _Snapshot(<String, dynamic>{'order_code': 'SD-1', 'total_amount': 899}),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('بدون تاريخ'), findsOneWidget);
  });

  testWidgets('a date stored as text formats', (WidgetTester tester) async {
    await _pump(
      tester,
      _Snapshot(<String, dynamic>{
        'order_code': 'SD-2',
        'order_date': '2026-12-11T18:20:00Z',
      }),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('بدون تاريخ'), findsNothing);
    expect(find.textContaining('ديسمبر'), findsWidgets);
  });

  testWidgets('an order with no status flags claims no state',
      (WidgetTester tester) async {
    await _pump(
      tester,
      _Snapshot(<String, dynamic>{'order_code': 'SD-3', 'total_amount': 1320}),
    );

    expect(tester.takeException(), isNull);
    // The delivery status line says "not set" instead of inventing a stage.
    expect(find.text('غير محدد'), findsWidgets);
  });

  testWidgets('an empty item list says so', (WidgetTester tester) async {
    await _pump(
      tester,
      _Snapshot(<String, dynamic>{'order_code': 'SD-4', 'orders': <dynamic>[]}),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('لا توجد منتجات في هذا الطلب'), findsOneWidget);
  });

  testWidgets('an order with no items field at all says the same',
      (WidgetTester tester) async {
    await _pump(tester, _Snapshot(<String, dynamic>{'order_code': 'SD-5'}));

    expect(tester.takeException(), isNull);
    expect(find.text('لا توجد منتجات في هذا الطلب'), findsOneWidget);
  });

  testWidgets('items with missing fields still draw', (WidgetTester tester) async {
    await _pump(
      tester,
      _Snapshot(<String, dynamic>{
        'order_code': 'SD-6',
        'orders': <dynamic>[
          <String, dynamic>{'title': 'Desk lamp'},
          <String, dynamic>{},
        ],
      }),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Desk lamp'), findsOneWidget);
    expect(find.text('منتج'), findsOneWidget);
    expect(find.text('1x'), findsNWidgets(2));
    expect(find.text('0 ج.م'), findsNWidgets(3));
  });

  testWidgets('a plain map works as well as a snapshot',
      (WidgetTester tester) async {
    await _pump(tester, <String, dynamic>{
      'order_code': 'SD-7',
      'total_amount': '1,299',
      'orders': <dynamic>[
        <String, dynamic>{'title': 'Desk lamp', 'qty': '3', 'tPrice': '899'},
      ],
    });

    expect(tester.takeException(), isNull);
    expect(find.text('SD-7'), findsOneWidget);
    expect(find.text('1,299 ج.م'), findsOneWidget);
    expect(find.text('899 ج.م'), findsOneWidget);
    expect(find.text('3x'), findsOneWidget);
  });

  testWidgets('an unreadable order says so instead of crashing',
      (WidgetTester tester) async {
    await _pump(tester, null);

    expect(tester.takeException(), isNull);
    expect(find.text('تعذر قراءة هذا الطلب'), findsOneWidget);
  });
}
