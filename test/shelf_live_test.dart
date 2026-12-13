// The shelf, driven the way the phone drives it: the real catalogue, the real
// data-URI photos, opened from a grid the way a shopper opens a product.

import 'dart:convert';
import 'dart:io';

import 'package:emart/services/reviews.dart';
import 'package:emart/services/shop_api.dart';
import 'package:emart/views/category_screen/items_details.dart';
import 'package:emart/views/category_screen/similar_products.dart';
import 'package:emart/views/home_screen/homeScreen.dart';
import 'package:emart/widgets_common/ordbek_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

List<Map<String, dynamic>> _catalogue() {
  final List<dynamic> raw =
      jsonDecode(File('test/fixtures/catalogue.json').readAsStringSync());
  return raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
}

void main() {
  testWidgets('a shelf card opens its product from the live screen',
      (WidgetTester tester) async {
    tester.binding.window.physicalSizeTestValue = const Size(1080, 3400);
    tester.binding.window.devicePixelRatioTestValue = 3.0;
    addTearDown(tester.binding.window.clearPhysicalSizeTestValue);
    addTearDown(tester.binding.window.clearDevicePixelRatioTestValue);

    final List<Map<String, dynamic>> all = _catalogue();
    for (final Map<String, dynamic> p in all) {
      p['p_quantity'] = 5;
    }
    ShopApi.products =
        () => Stream<List<Map<String, dynamic>>>.value(all);
    ReviewsSource.watch =
        (String id) => Stream<List<Review>>.value(const <Review>[]);

    // The shopper starts on the feed and opens a product from the grid.
    await tester.pumpWidget(GetMaterialApp(
      home: HomeBody(
        featured: all.where((p) => p['is_featured'] == true).toList(),
        products: all,
        greeting: 'نور',
        interactive: true,
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ProductCard).first);
    await tester.pumpAndSettle();
    expect(find.byType(ItemsDetails), findsOneWidget);

    // Down to the shelf, then a tap on a card itself, not on its text.
    final Finder shelfCard = find.descendant(
      of: find.byType(ListView),
      matching: find.byType(GestureDetector),
    );
    await tester.scrollUntilVisible(
      find.textContaining(''),
      400,
      scrollable: find.byType(Scrollable).first,
    ).catchError((_) {});
    await tester.pumpAndSettle();

    // Only the cards inside the shelf, never a card on the page underneath.
    final Finder cards = find.descendant(
      of: find.byType(SimilarProducts),
      matching: find.byType(GestureDetector),
    );
    expect(cards, findsWidgets, reason: 'the shelf did not render any card');

    // Which product the card stands for, read off the shelf itself.
    final String shelfName = tester
        .widget<Text>(find
            .descendant(
              of: find.byType(SimilarProducts),
              matching: find.byType(Text),
            )
            .at(1))
        .data!;

    await tester.ensureVisible(cards.first);
    await tester.pumpAndSettle();
    await tester.tap(cards.first);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    // The page on top is the one the card pointed at.
    expect(
      tester.widget<ItemsDetails>(find.byType(ItemsDetails)).title,
      shelfName,
      reason: 'tapping a shelf card did not open that product',
    );
    expect(shelfCard, findsWidgets);
  });
}
