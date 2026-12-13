import 'product_fields.dart';

/// Money in one place: "1,299 ج.م", thousands separated, no decimals.
///
/// Every screen shows a price through this, so the shop cannot show "EGP 2450"
/// on one screen and "1,899.00" on the next.
const String currencyLabel = 'ج.م';

String money(dynamic raw) {
  final int n = moneyValue(raw);
  final String digits = n.abs().toString();
  final StringBuffer out = StringBuffer();
  for (int i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
    out.write(digits[i]);
  }
  return '${n < 0 ? '-' : ''}$out $currencyLabel';
}

/// The price a product map carries, in the same format.
String productMoney(dynamic data) => money(data is Map ? data['p_price'] : null);
