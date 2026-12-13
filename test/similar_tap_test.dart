// Tapping a card in the "you may also like" row must open that product.

import 'package:emart/services/reviews.dart';
import 'package:emart/services/shop_api.dart';
import 'package:emart/views/category_screen/items_details.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'dart:async';

void main() {
  testWidgets('tapping a similar card opens that product',
      (WidgetTester tester) async {
    tester.binding.window.physicalSizeTestValue = const Size(1080, 3400);
    tester.binding.window.devicePixelRatioTestValue = 3.0;
    addTearDown(tester.binding.window.clearPhysicalSizeTestValue);
    addTearDown(tester.binding.window.clearDevicePixelRatioTestValue);

    final current = <String, dynamic>{
      'p_name': 'Wireless earbuds',
      'p_price': '1299',
      'p_quantity': '10',
      'p_colors': <int>[],
      'p_seller': 'Shop Demo Store',
      'vendor_id': 'v1',
      'p_desc': 'Case included',
      'p_imgs': <String>[],
      'p_category': 'Electronics',
      'p_subcategory': 'Audio',
    };
    final pool = <Map<String, dynamic>>[
      current,
      <String, dynamic>{
        '_id': 'b',
        'p_name': 'Bluetooth speaker',
        'p_price': 1899,
        'p_quantity': 10,
        'p_colors': <int>[],
        'p_seller': 'Shop Demo Store',
        'vendor_id': 'v1',
        'p_desc': 'Loud',
        'p_imgs': <String>[],
        'p_category': 'Electronics',
        'p_subcategory': 'Audio',
      },
    ];
    ReviewsSource.watch =
        (String id) => Stream<List<Review>>.value(const <Review>[]);
    ShopApi.products = () => Stream<List<Map<String, dynamic>>>.value(pool);

    await tester.pumpWidget(GetMaterialApp(
      // The shipped app runs right-to-left for Arabic; the shelf must still tap.
      builder: (BuildContext context, Widget? child) => Directionality(
          textDirection: TextDirection.rtl, child: child ?? const SizedBox()),
      home: ItemsDetails(title: 'Wireless earbuds', data: current),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Bluetooth speaker'), findsOneWidget,
        reason: 'the similar card did not render');

    // The shelf is the last block on a long page; bring it above the fixed bar
    // the way a shopper would before tapping.
    await tester.ensureVisible(find.text('Bluetooth speaker'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bluetooth speaker'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    // The new screen is on top and shows the product that was tapped.
    expect(find.byType(ItemsDetails, skipOffstage: false), findsNWidgets(2),
        reason: 'tapping the card did not open the product');
    expect(
        tester.widget<ItemsDetails>(find.byType(ItemsDetails).last).title,
        'Bluetooth speaker');
  });

  testWidgets('tapping a seeded product (numeric price) opens it',
      (WidgetTester tester) async {
    tester.binding.window.physicalSizeTestValue = const Size(1080, 3400);
    tester.binding.window.devicePixelRatioTestValue = 3.0;
    addTearDown(tester.binding.window.clearPhysicalSizeTestValue);
    addTearDown(tester.binding.window.clearDevicePixelRatioTestValue);

    // Shape of the 14 seeded products: numeric price and stock, no colours.
    final current = <String, dynamic>{
      'p_name': 'Wireless earbuds',
      'p_price': 1299,
      'p_quantity': 10,
      'p_colors': <int>[],
      'p_seller': 'Shop Demo Store',
      'p_desc': '',
      'p_imgs': <String>[],
      'p_category': 'Electronics',
      'p_subcategory': 'Audio',
    };
    final pool = <Map<String, dynamic>>[
      current,
      <String, dynamic>{
        '_id': 'b',
        'p_name': 'مكبر صوت بلوتوث',
        'p_price': 1899,
        'p_quantity': 4,
        'p_colors': <int>[],
        'p_seller': 'Shop Demo Store',
        'p_desc': '',
        'p_imgs': <String>[],
        'p_category': 'Electronics',
        'p_subcategory': 'Audio',
      },
    ];
    ReviewsSource.watch =
        (String id) => Stream<List<Review>>.value(const <Review>[]);
    ShopApi.products = () => Stream<List<Map<String, dynamic>>>.value(pool);

    await tester.pumpWidget(GetMaterialApp(
      home: ItemsDetails(title: 'Wireless earbuds', data: current),
    ));
    await tester.pumpAndSettle();

    expect(find.text('مكبر صوت بلوتوث'), findsOneWidget,
        reason: 'the similar card did not render');

    await tester.ensureVisible(find.text('مكبر صوت بلوتوث'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مكبر صوت بلوتوث'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(
        tester.widget<ItemsDetails>(find.byType(ItemsDetails).last).title,
        'مكبر صوت بلوتوث');
  });

  // The shelf streams from the shop, and the shop can answer twice (cache, then
  // server). If a second answer lands while the finger is down, the tap must
  // still open the product.
  testWidgets('a stream update mid-tap does not swallow the tap',
      (WidgetTester tester) async {
    tester.binding.window.physicalSizeTestValue = const Size(1080, 3400);
    tester.binding.window.devicePixelRatioTestValue = 3.0;
    addTearDown(tester.binding.window.clearPhysicalSizeTestValue);
    addTearDown(tester.binding.window.clearDevicePixelRatioTestValue);

    final current = <String, dynamic>{
      'p_name': 'Wireless earbuds',
      'p_price': 1299,
      'p_quantity': 10,
      'p_colors': <int>[],
      'p_seller': 'Shop Demo Store',
      'p_desc': '',
      'p_imgs': <String>[],
      'p_category': 'Electronics',
      'p_subcategory': 'Audio',
    };
    final other = <String, dynamic>{
      '_id': 'b',
      'p_name': 'Bluetooth speaker',
      'p_price': 1899,
      'p_quantity': 10,
      'p_colors': <int>[],
      'p_seller': 'Shop Demo Store',
      'p_desc': '',
      'p_imgs': <String>[],
      'p_category': 'Electronics',
      'p_subcategory': 'Audio',
    };
    final controller =
        StreamController<List<Map<String, dynamic>>>.broadcast();
    addTearDown(controller.close);
    ReviewsSource.watch =
        (String id) => Stream<List<Review>>.value(const <Review>[]);
    ShopApi.products = () => controller.stream;

    await tester.pumpWidget(GetMaterialApp(
      home: ItemsDetails(title: 'Wireless earbuds', data: current),
    ));
    controller.add(<Map<String, dynamic>>[current, other]);
    await tester.pumpAndSettle();
    expect(find.text('Bluetooth speaker'), findsOneWidget);

    final TestGesture gesture = await tester
        .startGesture(tester.getCenter(find.text('Bluetooth speaker')));
    await tester.pump(const Duration(milliseconds: 40));
    // Second snapshot, a fresh list of the same products.
    controller.add(
        <Map<String, dynamic>>[current, Map<String, dynamic>.from(other)]);
    await tester.pump(const Duration(milliseconds: 40));
    await gesture.up();
    // The new page's shelf keeps its skeleton until the shop answers it, so the
    // frames are pumped for a fixed time instead of waiting for stillness.
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(
        tester.widget<ItemsDetails>(find.byType(ItemsDetails).last).title,
        'Bluetooth speaker',
        reason: 'a rebuild while the finger was down ate the tap');
  });

  // The shelf used to ask the shop for a fresh stream on every rebuild, which
  // emptied the row for a frame and lost taps that landed in that frame.
  testWidgets('the shelf asks the shop once and keeps its cards on rebuild',
      (WidgetTester tester) async {
    tester.binding.window.physicalSizeTestValue = const Size(1080, 3400);
    tester.binding.window.devicePixelRatioTestValue = 3.0;
    addTearDown(tester.binding.window.clearPhysicalSizeTestValue);
    addTearDown(tester.binding.window.clearDevicePixelRatioTestValue);

    final current = <String, dynamic>{
      'p_name': 'Wireless earbuds',
      'p_price': 1299,
      'p_quantity': 10,
      'p_colors': <int>[],
      'p_seller': 'Shop Demo Store',
      'p_desc': '',
      'p_imgs': <String>[],
      'p_category': 'Electronics',
      'p_subcategory': 'Audio',
    };
    final other = <String, dynamic>{
      '_id': 'b',
      'p_name': 'Bluetooth speaker',
      'p_price': 1899,
      'p_quantity': 10,
      'p_colors': <int>[],
      'p_seller': 'Shop Demo Store',
      'p_desc': '',
      'p_imgs': <String>[],
      'p_category': 'Electronics',
      'p_subcategory': 'Audio',
    };
    int asks = 0;
    ReviewsSource.watch =
        (String id) => Stream<List<Review>>.value(const <Review>[]);
    ShopApi.products = () {
      asks++;
      return Stream<List<Map<String, dynamic>>>.value(
          <Map<String, dynamic>>[current, other]);
    };

    await tester.pumpWidget(GetMaterialApp(
      home: ItemsDetails(title: 'Wireless earbuds', data: current),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Bluetooth speaker'), findsOneWidget);

    // Change the quantity: the product screen rebuilds around the shelf.
    await tester.tap(find.byIcon(Icons.add_rounded).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_rounded).first);
    await tester.pumpAndSettle();

    expect(asks, 1, reason: 'the shelf resubscribed on a rebuild');
    expect(find.text('Bluetooth speaker'), findsOneWidget,
        reason: 'the shelf emptied itself on a rebuild');
  });
}
