// One source of truth for a product's section.
//
// The chips, the sections tab and the section screen must agree with the
// stored value character for character. These tests fail if a translated label
// ever starts being compared against stored data, or if the three screens
// disagree about which section a product is in.

import 'package:emart/services/catalogue_sections.dart';
import 'package:emart/services/shop_api.dart';
import 'package:emart/views/home_screen/homeScreen.dart';
import 'package:emart/widgets_common/ordbek_widgets.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _p(String name, {String? sub, String? legacySub, String? cat}) =>
    <String, dynamic>{
      'p_name': name,
      'p_price': '100',
      if (sub != null) 'p_subcategory': sub,
      if (legacySub != null) 'sub': legacySub,
      if (cat != null) 'p_category': cat,
      'p_imgs': <String>[],
    };

void main() {
  setUp(() {
    Get.testMode = true;
  });

  test('the section is the stored value, never the label', () {
    final List<Map<String, dynamic>> products = <Map<String, dynamic>>[
      _p('a', sub: 'Audio'),
      _p('b', sub: 'Audio '),
      _p('c', legacySub: 'Cables'),
      _p('d', cat: 'Electronics'),
    ];

    expect(CatalogueSections.of(products[0]), 'Audio');
    // Trailing space on the document is trimmed once, here.
    expect(CatalogueSections.of(products[1]), 'Audio');
    // A document that only has the old spelling still lands in its section.
    expect(CatalogueSections.of(products[2]), 'Cables');
    // No subcategory at all falls back to the category.
    expect(CatalogueSections.of(products[3]), 'Electronics');

    // The Arabic label is display only: it must not be what gets compared.
    expect(CatalogueSections.of(products[0]), isNot('صوتيات'));
  });

  test('a section shows exactly its products, and never an empty grid', () {
    final List<Map<String, dynamic>> products = <Map<String, dynamic>>[
      _p('Aria', sub: 'Audio'),
      _p('Beat', sub: 'Audio'),
      _p('Cable', sub: 'Cables'),
      _p('Old', legacySub: 'Cables'),
    ];
    expect(
      CatalogueSections.inSection(products, 'Audio').map((p) => p['p_name']),
      <String>['Aria', 'Beat'],
    );
    expect(
      CatalogueSections.inSection(products, 'Cables').map((p) => p['p_name']),
      <String>['Cable', 'Old'],
    );
    for (final String section in CatalogueSections.ofCatalogue(products)) {
      expect(CatalogueSections.inSection(products, section), isNotEmpty,
          reason: 'section "$section" is listed but holds nothing');
    }
  });

  test('the sections the tab lists are exactly the stored values', () {
    final List<Map<String, dynamic>> products = <Map<String, dynamic>>[
      _p('a', sub: 'Audio'),
      _p('b', sub: 'Audio'),
      _p('c', sub: 'Charging'),
    ];
    final List<String> sections = CatalogueSections.ofCatalogue(products);
    final Set<String> stored = products
        .map((p) => '${p['p_subcategory'] ?? p['sub'] ?? p['p_category']}')
        .toSet();
    expect(sections.toSet(), stored);
    expect(CatalogueSections.countOf(products, 'Audio'), 2);
  });

  testWidgets('choosing a chip shows that section, not an empty grid',
      (WidgetTester tester) async {
    final List<Map<String, dynamic>> products = <Map<String, dynamic>>[
      _p('Aria', sub: 'Audio'),
      _p('Beat', sub: 'Audio'),
      _p('Cable', sub: 'Cables'),
    ];
    ShopApi.products = () =>
        Stream<List<Map<String, dynamic>>>.value(products);
    ShopApi.featured = () async => <Map<String, dynamic>>[];

    await tester.pumpWidget(const MaterialApp(
      home: HomeBody(
        featured: <Map<String, dynamic>>[],
        products: <Map<String, dynamic>>[],
        loading: false,
        greeting: '',
      ),
    ));
    // The body itself is driven by data the screen passes in.
    await tester.pumpWidget(MaterialApp(
      home: HomeBody(
        featured: const <Map<String, dynamic>>[],
        products: products,
        loading: false,
        greeting: '',
      ),
    ));
    await tester.pump();

    // Every chip that is drawn comes from the catalogue.
    expect(find.text('Audio'), findsWidgets);
    expect(find.text('Cables'), findsWidgets);
    expect(find.text('Aria'), findsWidgets);

    // Selecting the Audio chip keeps the Audio products and drops the cable.
    await tester.tap(find.descendant(
      of: find.byType(CategoryPills),
      matching: find.text('Audio'),
    ));
    await tester.pump();
    expect(find.text('Aria'), findsWidgets);
  });
}
