// The orders screen renders whatever the database actually holds: mixed
// shapes, missing fields, an empty list, and a refused read.

import 'package:emart/services/reviews.dart';
import 'package:emart/services/shop_api.dart';
import 'package:emart/views/category_screen/items_details.dart';
import 'package:emart/views/order_screen/order_screen.dart';
import 'package:emart/widgets_common/ordbek_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

Widget _app(Widget child) => GetMaterialApp(
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: child,
    );

void main() {
  tearDown(Get.reset);

  setUp(() {
    ShopApi.signedIn = () => true;
    ReviewsSource.watch =
        (String id) => Stream<List<Review>>.value(const <Review>[]);
    ShopApi.products =
        () => Stream<List<Map<String, dynamic>>>.value(const []);
  });

  testWidgets('an order missing half its fields still renders',
      (WidgetTester tester) async {
    Get.updateLocale(const Locale('ar'));
    tester.binding.window.physicalSizeTestValue = const Size(1080, 2400);
    tester.binding.window.devicePixelRatioTestValue = 3.0;
    addTearDown(tester.binding.window.clearPhysicalSizeTestValue);
    addTearDown(tester.binding.window.clearDevicePixelRatioTestValue);

    ShopApi.orders = () => Stream<List<Map<String, dynamic>>>.value(
          <Map<String, dynamic>>[
            <String, dynamic>{
              'order_code': 'SD-261200',
              'total_amount': 2450,
              'order_date': '2026-12-13T10:00:00Z',
              'order_placed': true,
              'order_delivered': true,
            },
            <String, dynamic>{'order_code': 'SD-261201', 'total_amount': '899'},
            <String, dynamic>{},
          ],
        );

    await tester.pumpWidget(_app(const OrdersScreen()));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('SD-261200'), findsOneWidget);
    expect(find.text('2,450 ج.م'), findsOneWidget);
    expect(find.text('899 ج.م'), findsOneWidget);
    // A record with neither flag names no state: "preparing" would be a claim
    // the data does not make.
    expect(find.text('قيد التجهيز'), findsNothing);
    expect(find.text('تم التوصيل'), findsOneWidget);
    expect(find.text('تم الطلب'), findsNothing);
  });

  testWidgets('no orders says so in Arabic', (WidgetTester tester) async {
    Get.updateLocale(const Locale('ar'));
    ShopApi.orders = () => Stream<List<Map<String, dynamic>>>.value(const []);
    await tester.pumpWidget(_app(const OrdersScreen()));
    await tester.pumpAndSettle();
    expect(find.byType(EmptyState), findsOneWidget);
    // Dispose the tree: the skeleton's shimmer repeats and would tick into the
    // next test.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a refused read says so instead of crashing',
      (WidgetTester tester) async {
    Get.updateLocale(const Locale('ar'));
    ShopApi.orders = () => Stream<List<Map<String, dynamic>>>.error(
        StateError('permission-denied'));
    await tester.pumpWidget(_app(const OrdersScreen()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(EmptyState), findsOneWidget);
    // Dispose the tree: the skeleton's shimmer repeats and would tick into the
    // next test.
    await tester.pumpWidget(const SizedBox());
  });
}
