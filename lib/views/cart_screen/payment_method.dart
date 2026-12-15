import 'package:emart/l10n/tr.dart';
import 'package:emart/consts/consts.dart';
import 'package:emart/services/money.dart';
import 'package:emart/theme/ordbek.dart';
import 'package:emart/controllers/cart_controller.dart';
import 'package:emart/views/home_screen/home.dart';
import 'package:emart/widgets_common/loading_indecator.dart';

import '../../widgets_common/our_button.dart';

/// Checkout supports cash on delivery only.
///
/// There is no payment gateway wired up, so the app never claims an order was
/// paid. Card and wallet payment is shown as unavailable instead of being a
/// label that does nothing.
class PaymentMethods extends StatelessWidget {
  const PaymentMethods({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    var controller = Get.find<CartController>();

    return Scaffold(
      backgroundColor: whiteColor,
      appBar: AppBar(
        title: tr("Payment").text.fontFamily(semibold).color(darkFontGrey).make(),
      ),
      bottomNavigationBar: SizedBox(
        height: 60,
        child: controller.placingOrder.value
            ? Center(child: loadingIndicator())
            : ourButton(
                onPress: () async {
                  await controller.placeMyOrder(
                    orderPaymentMethod: cashOnDelivery,
                    totalAmount: controller.grandTotal,
                  );
                  // The order exists now; emptying the cart is cleanup and does
                  // not need to hold the shopper on this screen for another
                  // round trip.
                  controller.clearCart();
                  VxToast.show(context, msg: tr("Order placed. Pay on delivery."));
                  Get.offAll(Home());
                },
                color: redColor,
                textColor: whiteColor,
                title: tr("Place my order"),
              ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            "How you will pay"
                .text
                .fontFamily(semibold)
                .color(darkFontGrey)
                .make(),
            10.heightBox,
            // What the customer is about to pay, with delivery in it.
            Obx(() => Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                      color: whiteColor, borderRadius: Ordbek.cardRadius),
                  child: Column(
                    children: <Widget>[
                      Row(children: [
                        Expanded(
                            child: Text(tr('Items'),
                                style: Ordbek.body.copyWith(fontSize: 14))),
                        Text(money(controller.totalP.value),
                            style: Ordbek.body.copyWith(fontSize: 14)),
                      ]),
                      6.heightBox,
                      Row(children: [
                        Expanded(
                            child: Text(
                                '${tr('Delivery')} · ${controller.chosenZone?.name ?? ''}',
                                style: Ordbek.body.copyWith(fontSize: 14))),
                        Text(money(controller.deliveryFee.value.round()),
                            style: Ordbek.body.copyWith(fontSize: 14)),
                      ]),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Divider(height: 1),
                      ),
                      Row(children: [
                        Expanded(
                            child: Text(tr('Total'),
                                style: Ordbek.title.copyWith(fontSize: 15))),
                        Text(money(controller.grandTotal),
                            style: Ordbek.title.copyWith(
                                fontSize: 16, color: brandColor)),
                      ]),
                    ],
                  ),
                )),

            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: redColor, width: 2),
              ),
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Image.asset(imgCod, width: 80, height: 50, fit: BoxFit.cover),
                  12.widthBox,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        "Cash on delivery"
                            .text
                            .fontFamily(semibold)
                            .color(darkFontGrey)
                            .make(),
                        4.heightBox,
                        "Pay the courier in cash when your order arrives."
                            .text
                            .color(darkFontGrey)
                            .make(),
                      ],
                    ),
                  ),
                  const Icon(Icons.check_circle, color: Colors.green),
                ],
              ),
            ),
            20.heightBox,
            tr("Amount due on delivery").text.color(darkFontGrey).make(),
            4.heightBox,
            "${controller.totalP.value}"
                .numCurrency
                .text
                .color(redColor)
                .fontFamily(bold)
                .size(22)
                .make(),
            20.heightBox,
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: textfieldGrey),
              ),
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Icon(Icons.credit_card, color: Colors.grey),
                  12.widthBox,
                  Expanded(
                    child: tr("Card or wallet payment")
                        .text
                        .color(Colors.grey)
                        .make(),
                  ),
                  tr("Coming soon").text.color(Colors.grey).size(12).make(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
