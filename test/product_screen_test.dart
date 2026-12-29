// The product screen on a product that has no colour options, and on one that
// has them.
//
// The screenshot from the phone showed an empty "اللون:" row and a stepper
// stuck at 0 with the total at 0.00, on a product whose price is stored as a
// number: the stepper's handler called int.parse() on that number, threw, and
// the screen stayed exactly as it was. Nothing could be added to the cart.

import 'package:emart/services/reviews.dart';
import 'package:emart/services/shop_api.dart';
import 'package:emart/views/category_screen/items_details.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

Map<String, dynamic> _product({
  Object? price = 120,
  Object? stock = 10,
  List<int> colours = const <int>[],
}) =>
    <String, dynamic>{
      'p_name': 'Tempered glass screen protector',
      'p_price': price,
      'p_quantity': stock,
      'p_colors': colours,
      'p_seller': 'Shop Demo Store',
      'vendor_id': 'v1',
      'p_desc': 'Two pack, easy to align',
      'p_imgs': <String>[],
    };

Future<void> _open(WidgetTester tester, Map<String, dynamic> data) async {
  tester.binding.window.physicalSizeTestValue = const Size(1080, 2400);
  tester.binding.window.devicePixelRatioTestValue = 3.0;
  addTearDown(tester.binding.window.clearPhysicalSizeTestValue);
  addTearDown(tester.binding.window.clearDevicePixelRatioTestValue);
  await tester.pumpWidget(GetMaterialApp(
    home: ItemsDetails(title: '${data['p_name']}', data: data),
  ));
  await tester.pump();
}

void main() {
  setUp(() {
    // The product screen reads its reviews through this seam, so the tests do
    // not need a Firebase app.
    ReviewsSource.watch =
        (String productId) => Stream<List<Review>>.value(const <Review>[]);
    // And the "you may also like" row reads the shop through its own seam.
    ShopApi.products = () => Stream<List<Map<String, dynamic>>>.value(
          const <Map<String, dynamic>>[],
        );
  });

  testWidgets('a product with no colours shows no colour row and opens at one',
      (WidgetTester tester) async {
    await _open(tester, _product());

    // The label alone, with nothing to tap, is what he was looking at.
    expect(find.text('Color: '), findsNothing);
    // One is already in the basket, and the total is that one's price.
    expect(find.text('1'), findsOneWidget);
    expect(find.text('120 ج.م'), findsWidgets);
  });

  testWidgets('the stepper works when the price is stored as a number',
      (WidgetTester tester) async {
    await _open(tester, _product());

    // The stepper sits at the bottom of the page, below the default 800x600
    // test surface, so it has to be scrolled into view before it can be hit.
    await tester.ensureVisible(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pump();
    expect(find.text('2'), findsOneWidget);
    expect(find.text('240 ج.م'), findsOneWidget);

    await tester.ensureVisible(find.byIcon(Icons.remove_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.remove_rounded));
    await tester.pump();
    expect(find.text('1'), findsOneWidget);
    expect(find.text('120 ج.م'), findsWidgets);
  });

  testWidgets('the stepper works when the price is stored as text',
      (WidgetTester tester) async {
    await _open(tester, _product(price: '1299', stock: '10'));

    expect(find.text('1,299 ج.م'), findsWidgets);
    await tester.ensureVisible(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pump();
    expect(find.text('2,598 ج.م'), findsOneWidget);
  });

  testWidgets('a product with colours still shows them to choose from',
      (WidgetTester tester) async {
    await _open(tester, _product(colours: <int>[0xFF2196F3, 0xFFFF5252]));

    expect(find.text('Color: '), findsOneWidget);
    expect(find.byIcon(Icons.done), findsOneWidget);
  });
}
