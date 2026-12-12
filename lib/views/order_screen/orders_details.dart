import 'package:emart/l10n/tr.dart';
import 'package:emart/consts/consts.dart';
import 'package:emart/views/order_screen/components/order_place_details.dart';
import 'package:intl/intl.dart' as intl;

import 'components/order_status.dart';
import 'package:emart/services/dates.dart';

class OrdersDetails extends StatelessWidget {
  final dynamic data;

  const OrdersDetails({Key? key, this.data}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: whiteColor,
      appBar: AppBar(
        title: tr("Order Details")
            .text
            .fontFamily(semibold)
            .color(darkFontGrey)
            .make(),
      ),
      body: Padding(
        padding: const EdgeInsets.all(8.0),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            children: [
              orderStatus(
                color: redColor,
                icon: Icons.done,
                title: "placed",
                showDone: data['order_placed'],
              ),
              orderStatus(
                color: Colors.blue,
                icon: Icons.thumb_up,
                title: tr("Confirmed"),
                showDone: data['order_confirmed'],
              ),
              orderStatus(
                color: Colors.yellow,
                icon: Icons.car_crash,
                title: tr("On delivery"),
                showDone: data['order_on_delivery'],
              ),
              orderStatus(
                color: Colors.purple,
                icon: Icons.done_all_rounded,
                title: tr("Delivered"),
                showDone: data['order_delivered'],
              ),
              if (orderField(data, 'order_returned') == true)
                orderStatus(
                  color: redColor,
                  icon: Icons.assignment_return,
                  title: tr("Returned"),
                  showDone: true,
                ),
              const Divider(),
              10.heightBox,
              Column(
                children: [
                  orderPlaceDetails(
                      d1: data['order_code'],
                      d2: data['shipping_method'],
                      title1: "Order Code",
                      title2: "Shipping method"),
                  orderPlaceDetails(
                      d1: orderDate(data),
                      d2: data['payment_method'] ?? cashOnDelivery,
                      title1: "Order Date",
                      title2: "Payment method"),
                  orderPlaceDetails(
                      d1: data['payment_status'] ?? paymentStatusUnpaid,
                      d2: 'order placed',
                      title1: "Payment Status",
                      title2: "Delivery Status"),
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            tr("Shipping Address").text.fontFamily(semibold).make(),
                            "${data['order_by_name']}".text.make(),
                            "${data['order_by_email']}".text.make(),
                            "${data['order_by_address']}".text.make(),
                            "${data['order_by_city']}".text.make(),
                            "${data['order_by_state']}".text.make(),
                            "${data['order_by_phone']}".text.make(),
                            "${data['order_by_postalCode']}".text.make(),
                          ],
                        ),
                        SizedBox(
                          width: 130,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.start,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              tr("Total Amount").text.fontFamily(semibold).make(),
                              "${data['total_amount']}"
                                  .text
                                  .color(redColor)
                                  .fontFamily(bold)
                                  .make(),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )
                ],
              ).box.outerShadowSm.white.make(),
              const Divider(),
              10.heightBox,
              "Order Product"
                  .text
                  .size(16)
                  .color(darkFontGrey)
                  .fontFamily(semibold)
                  .makeCentered(),
              10.heightBox,
              ListView(
                physics: const NeverScrollableScrollPhysics(),
                shrinkWrap: true,
                children: List.generate(data['orders'], (index) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      orderPlaceDetails(
                          title1: data['orders'][index]['title'],
                          title2: data['orders'][index]['tPrice'],
                          d1: "${data['orders'][index]['qty']}x",
                          d2: "Refundable"),
                      // A product sold without a colour has none to show, and
                      // Color(null) would throw and take the whole screen down.
                      if (data['orders'][index]['color'] is int)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Container(
                            width: 30,
                            height: 20,
                            color: Color(data['orders'][index]['color']),
                          ),
                        ),
                      const Divider(),
                    ],
                  );
                }).toList(),
              )
                  .box
                  .outerShadowMd
                  .white
                  .margin(const EdgeInsets.only(bottom: 4))
                  .make(),
              20.heightBox,
            ],
          ),
        ),
      ),
    );
  }
}

/// Reads an optional field from an order document.
///
/// Order documents in the demo shop, and older ones in the wild, do not all
/// carry every field. Reading a missing field throws "field does not exist
/// within the DocumentSnapshotPlatform", which is what crashed this screen;
/// a missing field is an absent value, not an error.
dynamic orderField(dynamic data, String field, {dynamic fallback}) {
  try {
    return data[field] ?? fallback;
  } catch (_) {
    return fallback;
  }
}

/// The order date, formatted, whether it was stored as a timestamp or as text.
String orderDate(dynamic data) {
  final dynamic raw = orderField(data, 'order_date');
  if (raw == null) return '';
  // Stored as a Timestamp by the app, but a seeded order carries an ISO
  // string: both format, and an unreadable one shows as empty instead of
  // taking the screen down.
  return formatDate(raw);
}
