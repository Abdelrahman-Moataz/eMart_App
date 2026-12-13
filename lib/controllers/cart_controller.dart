import 'package:emart/consts/consts.dart';
import 'package:emart/l10n/tr.dart';
import 'package:emart/services/auth_errors.dart';
import 'package:emart/controllers/home_controller.dart';
import 'dart:math';
import 'package:emart/services/doc.dart';
import 'package:emart/services/product_fields.dart';

class CartController extends GetxController {
  var totalP = 0.obs;

  // text controller for shipping details

  var addressController = TextEditingController();
  var cityController = TextEditingController();
  var stateController = TextEditingController();
  var postalCodeController = TextEditingController();
  var phoneController = TextEditingController();

  var paymentIndex = 0.obs;

  late dynamic productSnapshot;
  var products = [];
  var vendors = [];

  var placingOrder = false.obs;

  calculate(data) {
    totalP.value = 0;
    for (var i = 0; i < data.length; i++) {
      // tPrice is a number in some cart documents and text in others, and it
      // can be missing. int.parse on "1,299" throws, which froze the cart.
      totalP.value = totalP.value + moneyValue(docField(data[i], 'tPrice'));
    }
  }

  changePaymentIndex(index) {
    paymentIndex.value = index;
  }

  placeMyOrder({required orderPaymentMethod, required totalAmount}) async {
    placingOrder(true);
    try {
      await getProductDetails();

      await fireStore.collection(ordersCollection).doc().set({
        'order_code': _generateOrderCode(),
        'order_date': FieldValue.serverTimestamp(),
        'order_by': currentUser!.uid,
        'order_by_name': Get.find<HomeController>().userName,
        'order_by_email': currentUser!.email,
        'order_by_address': addressController.text,
        'order_by_state': stateController.text,
        'order_by_city': cityController.text,
        'order_by_phone': phoneController.text,
        'order_by_postalCode': postalCodeController.text,
        'shipping_method': "Home Delivery",
        'payment_method': orderPaymentMethod,
        // Nothing is charged in the app. The order is paid in cash to the
        // courier, so it starts as unpaid and only the vendor marks it paid.
        'payment_status': paymentStatusUnpaid,
        'order_placed': true,
        'order_confirmed': false,
        'order_delivered': false,
        'order_on_delivery': false,
        'total_amount': totalAmount,
        'orders': FieldValue.arrayUnion(products),
        'vendors': FieldValue.arrayUnion(vendors)
      });
    } catch (e) {
      Get.snackbar(tr('Order not placed'), friendlyError(e),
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
      products.add({
        'color': productSnapshot[i]['color'],
        'img': productSnapshot[i]['img'],
        'vendor_id': productSnapshot[i]['vendor_id'],
        'tPrice': productSnapshot[i]['tPrice'],
        'qty': productSnapshot[i]['qty'],
        'title': productSnapshot[i]['title'],
      });
      vendors.add(productSnapshot[i]['vendor_id']);
    }
  }

  clearCart() {
    for (var i = 0; i < productSnapshot.length; i++) {
      fireStore.collection(cartCollection).doc(productSnapshot[i].id).delete();
    }
  }
}
