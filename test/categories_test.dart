// The Categories tab must come from the catalogue, not from a template list.
//
// The shipped app once showed Super Market, Pharmacy, Restaurants, Stationery,
// Bakery, Ride and Train Tickets - leftovers from the eMart template that have
// nothing to do with what the shop sells. These tests fail if that comes back.

import 'package:emart/l10n/tr.dart';
import 'package:emart/services/shop_api.dart';
import 'package:emart/views/category_screen/category_screen.dart';
import 'package:emart/views/home_screen/homeScreen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

Map<String, dynamic> _p(String name, String sub, {bool featured = false}) =>
    <String, dynamic>{
      'p_name': name,
      'p_price': '100',
      'p_subcategory': sub,
      'p_category': 'Electronics',
      'is_featured': featured,
      'p_imgs': <String>[],
    };

void main() {
  testWidgets('the tab lists the sections the catalogue actually has',
      (WidgetTester tester) async {
    final List<Map<String, dynamic>> products = <Map<String, dynamic>>[
      _p('A', 'Audio'),
      _p('B', 'Audio'),
      _p('C', 'Audio'),
      _p('D', 'Charging'),
      _p('E', 'Charging'),
      _p('F', 'Cables'),
      _p('G', 'Storage'),
    ];
    ShopApi.products = () => Stream<List<Map<String, dynamic>>>.value(products);

    await tester.pumpWidget(const GetMaterialApp(
      locale: Locale('ar'),
      home: CategoryScreen(),
    ));
    await tester.pumpAndSettle();

    // The real sections, in Arabic, with their counts.
    expect(find.text(tr('Audio')), findsOneWidget);
    expect(find.text(tr('Charging')), findsOneWidget);
    expect(find.text(tr('Cables')), findsOneWidget);
    expect(find.text(tr('Storage')), findsOneWidget);
    expect(find.text('3 ${tr('products')}'), findsOneWidget);
    expect(find.text('2 ${tr('products')}'), findsOneWidget);

    // Nothing from the old template.
    for (final String gone in <String>[
      'Super Market',
      'Pharmacy',
      'Restaurants',
      'Stationery',
      'Bakery',
      'Ride',
      'Train Tickets',
    ]) {
      expect(find.text(gone), findsNothing,
          reason: 'the template category $gone is still on the tab');
    }
  });

  testWidgets('a failed catalogue read says so instead of staying blank',
      (WidgetTester tester) async {
    ShopApi.products = () =>
        Stream<List<Map<String, dynamic>>>.error(Exception('no network'));

    await tester.pumpWidget(const GetMaterialApp(
      locale: Locale('ar'),
      home: HomeScreen(),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text(tr('The shop could not load')), findsOneWidget);
    expect(find.text(tr('Try again')), findsOneWidget);
  });
}
