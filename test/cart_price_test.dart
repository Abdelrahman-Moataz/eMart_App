import 'package:emart/controllers/cart_controller.dart';
import 'package:emart/services/doc.dart';
import 'package:emart/services/money.dart';
import 'package:emart/services/product_fields.dart';
import 'package:flutter_test/flutter_test.dart';

/// The cart keeps its price in `t_price` and the order view calls the same
/// value `tPrice`. Reading only the camelCase name priced every cart line at
/// zero, and every order written from the cart at zero with it.
void main() {
  Map<String, dynamic> row(String column, Object? value) => <String, dynamic>{
        'id': 'cart1',
        'added_by': 'a-uid',
        'title': 'External SSD 1TB',
        'img': 'data:image/jpeg;base64,/9j/',
        'color': 4294198070,
        'qty': 1,
        column: value,
        'vendor_id': 'a-vendor',
      };

  test('a cart row as the table stores it prices the line', () {
    final Map<String, dynamic> stored = row('t_price', '3400');
    expect(cartPrice(stored), '3400');
    expect(money(cartPrice(stored)), '3,400 ج.م');
  });

  test('the cart total is the sum of the lines the table returns', () {
    final CartController cart = CartController();
    cart.calculate(<dynamic>[row('t_price', '3400'), row('t_price', '450')]);
    expect(cart.totalP.value, 3850);
  });

  test('several lines add up, mixed text and numbers included', () {
    final CartController cart = CartController();
    cart.calculate(<dynamic>[
      row('t_price', '3400'),
      row('t_price', 450),
      row('t_price', '1,299'),
      row('t_price', '90'),
    ]);
    expect(cart.totalP.value, 5239);
  });

  test('a row that still carries the view name is priced too', () {
    expect(cartPrice(row('tPrice', '250')), '250');
  });

  test('an empty column falls through to the other name', () {
    final Map<String, dynamic> both = row('t_price', '')
      ..['tPrice'] = '99';
    expect(cartPrice(both), '99');
  });

  test('a line with no price at all is zero, not an error', () {
    expect(cartPrice(<String, dynamic>{'id': 'x'}), isNull);
    expect(moneyValue(cartPrice(<String, dynamic>{'id': 'x'})), 0);
  });

  test('the line item sent to the order carries the price', () {
    final CartController cart = CartController();
    cart.productSnapshot = <Map<String, dynamic>>[row('t_price', '3400')];
    cart.getProductDetails();
    expect(cart.products.first['tPrice'], '3400');
  });
}
