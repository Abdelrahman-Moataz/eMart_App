// The home screen must actually show the catalogue once Firestore answers.
//
// This guards the bug where the screen rebuilt its stream on every frame and
// stayed on skeletons forever, which on a phone looks like an empty shop.

import 'package:emart/services/shop_api.dart';
import 'package:emart/views/home_screen/homeScreen.dart';
import 'package:emart/widgets_common/ordbek_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

Map<String, dynamic> _product(String id, String name, int price, {bool featured = false}) => <String, dynamic>{
      '_id': id,
      'p_name': name,
      'p_price': price,
      'p_category': 'Electronics',
      'p_subcategory': 'Audio',
      'p_seller': 'Shop Demo Store',
      'is_featured': featured,
    };

void main() {
  setUp(() {
    ShopApi.featured = () async => <Map<String, dynamic>>[
          _product('f1', 'Featured buds', 1299, featured: true),
        ];
    ShopApi.products = () => Stream<List<Map<String, dynamic>>>.value(
          <Map<String, dynamic>>[
            _product('p1', 'Wireless earbuds', 1299, featured: true),
            _product('p2', 'Power bank', 1150),
            _product('p3', 'USB-C cable', 120),
          ],
        );
  });

  testWidgets('the catalogue appears once the stream answers',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 1600));
    await tester.pumpWidget(
      GetMaterialApp(
        locale: const Locale('ar'),
        home: const HomeScreen(),
      ),
    );

    // Give the future and the stream a few frames to deliver.
    for (int i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(tester.takeException(), isNull);
    expect(find.byType(ProductCard), findsWidgets,
        reason: 'the shop stayed empty after the data arrived');
    expect(
      find.textContaining('Wireless earbuds', skipOffstage: false),
      findsWidgets,
    );
  });
}
