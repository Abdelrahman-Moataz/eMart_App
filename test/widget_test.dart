// A first smoke test: the app boots on the splash screen and paints the brand.

import 'package:emart/consts/strings.dart';
import 'package:emart/main.dart';
import 'package:emart/services/shop_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the app boots on the splash screen', (WidgetTester tester) async {
    ShopApi.featured = () async => <Map<String, dynamic>>[];
    ShopApi.products = () => Stream<List<Map<String, dynamic>>>.value(
          <Map<String, dynamic>>[],
        );

    await tester.pumpWidget(const MyApp());
    await tester.pump(const Duration(milliseconds: 300));

    expect(tester.takeException(), isNull);
    expect(find.text(appName), findsOneWidget);
    expect(find.text('الإصدار $appVersion'), findsOneWidget);

    // Let the handover timer fire so the test does not end with a live timer.
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });
}
