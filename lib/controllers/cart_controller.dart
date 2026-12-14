import 'package:emart/consts/consts.dart';
import 'package:emart/l10n/tr.dart';
import 'package:emart/services/auth_errors.dart';
import 'package:emart/services/data_errors.dart';
import 'package:emart/controllers/home_controller.dart';
import 'dart:math';
import 'package:emart/services/doc.dart';
import 'package:emart/services/product_fields.dart';
import 'package:emart/services/store.dart';

class CartController extends GetxController {
  var totalP = 0.obs;

  // text controller for shipping details

  var addressController = TextEditingController();
  var cityController = TextEditingController();
  var stateController = TextEditingController();
  var postalCodeController = TextEditingController();
  var phoneController = TextEditingController();

  var paymentIndex = 0.obs;

  /// The cart rows as the screen sees them, each with its id in `_id`.
  List<Map<String, dynamic>> productSnapshot = <Map<String, dynamic>>[];

  var products = [];
  var vendors = [];

  var placingOrder = false.obs;

  calculate(data) {
    totalP.value = 0;
    for (var i = 0; i < data.length; i++) {
      // The price is a number in some cart rows and text in others, and it can
      // be missing. int.parse on "1,299" throws, which froze the cart.
      totalP.value = totalP.value + moneyValue(cartPrice(data[i]));
    }
  }

  changePaymentIndex(index) {
    paymentIndex.value = index;
  }

  /// Places the order.
  ///
  /// One call to `place_order`: the order row and its line items are written
  /// together, so a vendor never sees an order with no items, and a refusal
  /// leaves nothing behind.
  placeMyOrder({required orderPaymentMethod, required totalAmount}) async {
    placingOrder(true);
    try {
      getProductDetails();

      final String orderId = await Store.placeOrder(
        order: <String, dynamic>{
          'order_code': _generateOrderCode(),
          'order_date': DateTime.now().toUtc().toIso8601String(),
          'order_by_name': Get.find<HomeController>().userName,
          'order_by_email': Store.myEmail,
          'order_by_address': addressController.text,
          'order_by_state': stateController.text,
          'order_by_city': cityController.text,
          'order_by_phone': phoneController.text,
          'order_by_postalcode': postalCodeController.text,
          'shipping_method': 'Home Delivery',
          'payment_method': orderPaymentMethod,
          // Nothing is charged in the app. The order is paid in cash to the
          // courier, so it starts as unpaid and only the vendor marks it paid.
          'total_amount': totalAmount,
        },
        items: List<Map<String, dynamic>>.from(products),
      );
      debugPrint('order placed: $orderId');
    } catch (e) {
      Get.snackbar(tr('Order not placed'), friendlyDataError(e),
          snackPosition: SnackPosition.BOTTOM);
      rethrow;
    } finally {
      placingOrder(false);
    }
  }

  /// Readable, near-unique order code, e.g. EM-261210-4821.
  String _generateOrderCode() {
    final now = DateTime.now();
    final date = "${now.year.toString().substring(2)}"
        "${now.month.toString().padLeft(2, '0')}"
        "${now.day.toString().padLeft(2, '0')}";
    final random = Random().nextInt(9000) + 1000;
    return "EM-$date-$random";
  }

  getProductDetails() {
    products.clear();
    vendors.clear();
    for (var i = 0; i < productSnapshot.length; i++) {
      final Map<String, dynamic> row = productSnapshot[i];
      final String vendorId = '${docField(row, 'vendor_id') ?? ''}';
      final String productId = '${docField(row, 'product_id') ?? ''}';
      products.add(<String, dynamic>{
        'product_id': productId.isEmpty ? null : productId,
        'vendor_id': vendorId.isEmpty ? null : vendorId,
        'title': '${docField(row, 'title') ?? ''}',
        'img': '${docField(row, 'img') ?? ''}',
        'color': docField(row, 'color'),
        'qty': docField(row, 'qty') ?? 1,
        'tPrice': '${cartPrice(row) ?? ''}',
      });
      if (vendorId.isNotEmpty) vendors.add(vendorId);
    }
  }

  /// Empties the cart in one statement, and only the rows the policy allows
  /// (the shopper's own).
  clearCart() async {
    final List<String> ids = <String>[];
    for (final Map<String, dynamic> row in productSnapshot) {
      final String id = '${row['_id'] ?? row['id'] ?? ''}';
      if (id.isNotEmpty) ids.add(id);
    }
    if (ids.isEmpty) return;
    await Store.clearCart(ids);
  }
}
