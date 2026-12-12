// The "products you may also like" row: the same shelf first, ordered by how
// close the price is, and nothing at all when the product has no neighbours.
//
// The catalogue's categories cannot do this job (35 of 36 products are
// "Electronics"), which is why the shelf is the subcategory.

import 'package:emart/services/similar_products.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> p(String id,
        {String shelf = 'Audio',
        String aisle = 'Electronics',
        int price = 1000,
        String name = ''}) =>
    <String, dynamic>{
      '_id': id,
      'p_name': name.isEmpty ? id : name,
      'p_subcategory': shelf,
      'p_category': aisle,
      'p_price': price,
    };

void main() {
  final Map<String, dynamic> current = p('self', price: 1000);

  test('the product itself never appears in its own row', () {
    final picks = similarProducts(current, <Map<String, dynamic>>[
      current,
      p('a'),
      p('b'),
    ]);
    expect(picks.map((e) => e['_id']), isNot(contains('self')));
  });

  test('the same shelf comes first, ordered by how close the price is', () {
    final picks = similarProducts(current, <Map<String, dynamic>>[
      p('far', price: 5000),
      p('near', price: 1100),
      p('middle', price: 1600),
    ]);
    expect(picks.map((e) => e['_id']).toList(), <String>['near', 'middle', 'far']);
  });

  test('another shelf in the same category only tops the row up', () {
    final picks = similarProducts(current, <Map<String, dynamic>>[
      p('shelf1', price: 1000),
      p('other-shelf', shelf: 'Charging', price: 1000),
    ]);
    expect(picks.first['_id'], 'shelf1');
    expect(picks.map((e) => e['_id']), contains('other-shelf'));
  });

  test('a product from another category is never offered', () {
    final picks = similarProducts(current, <Map<String, dynamic>>[
      p('restaurant', shelf: 'Grill', aisle: 'Restaurants', price: 1000),
    ]);
    expect(picks, isEmpty);
  });

  test('nothing to offer means an empty row, so the section can be hidden', () {
    expect(similarProducts(current, const <Map<String, dynamic>>[]), isEmpty);
  });

  test('the row stops at six', () {
    final pool = List<Map<String, dynamic>>.generate(
        10, (i) => p('p$i', price: 1000 + i * 10));
    expect(similarProducts(current, pool).length, 6);
  });

  test('a full shelf does not need topping up from the category', () {
    final pool = <Map<String, dynamic>>[
      p('s1', price: 1000),
      p('s2', price: 1010),
      p('s3', price: 1020),
      p('elsewhere', shelf: 'Cables', price: 1000),
    ];
    final picks = similarProducts(current, pool);
    expect(picks.map((e) => e['_id']), isNot(contains('elsewhere')));
  });
}
