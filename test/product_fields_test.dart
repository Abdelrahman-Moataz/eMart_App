// The catalogue holds p_price and p_quantity in two shapes: numbers on the
// seeded products and text on the ones saved from the vendor screen. The
// product screen used int.parse on both, which throws on the number shape, and
// an exception inside a button handler changes nothing on screen - the stepper
// looked dead and the product could not be added to the cart.

import 'package:emart/services/product_fields.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a price stored as a number reads as that number', () {
    expect(productPrice({'p_price': 120}), 120);
    expect(productPrice({'p_price': 3400}), 3400);
  });

  test('a price stored as text reads as the same number', () {
    expect(productPrice({'p_price': '1299'}), 1299);
    expect(productPrice({'p_price': '1299.00'}), 1299);
    expect(productPrice({'p_price': ' 950 '}), 950);
  });

  test('stock reads the same way as the price', () {
    expect(productStock({'p_quantity': 10}), 10);
    expect(productStock({'p_quantity': '10'}), 10);
  });

  test('a missing or unreadable value is zero, never an exception', () {
    expect(productPrice({}), 0);
    expect(productPrice({'p_price': null}), 0);
    expect(productPrice({'p_price': 'not a price'}), 0);
    expect(productPrice(null), 0);
    expect(productStock({}), 0);
    expect(productStock({'p_quantity': <String>[]}), 0);
  });

  test('a double price rounds to whole pounds', () {
    expect(productPrice({'p_price': 119.6}), 120);
  });
}
