import 'package:emart/l10n/tr.dart';
import 'package:emart/consts/consts.dart';
import 'package:intl/intl.dart' as intl;

import '../../services/firestore_services.dart';
import '../../widgets_common/loading_indecator.dart';
import 'components/order_place_details.dart';
import 'components/order_status.dart';

class Dummy extends StatelessWidget {
  final dynamic data;

  const Dummy({Key? key, this.data}) : super(key: key);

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
        body: StreamBuilder(
            stream: FireStoreServices.getAllOrders(),
            builder:
                (BuildContext context,
                    AsyncSnapshot<List<Map<String, dynamic>>> snapshot) {
              if (!snapshot.hasData) {
                return Center(
                  child: loadingIndicator(),
                );
              } else if (snapshot.data!.isEmpty) {
                return tr("No orders yet!").text.color(darkFontGrey).makeCentered();
              } else {
                //var data = snapshot.data!.docs;
                return Padding(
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
                                d1: intl.DateFormat()
                                    .add_yMd()
                                    .format((data['order_date'].toDate())),
                                d2: data['shipping_method'],
                                title1: "Order Date",
                                title2: "Payment method"),
                            orderPlaceDetails(
                                d1: "Unpaid",
                                d2: 'order placed',
                                title1: "Payment Status",
                                title2: "Delivery Status"),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      "Shipping Address"
                                          .text
                                          .fontFamily(semibold)
                                          .make(),
                                      "${data['order_by_name']}".text.make(),
                                      "${data['order_by_email']}".text.make(),
                                      "${data['order_by_address']}".text.make(),
                                      "${data['order_by_city']}".text.make(),
                                      "${data['order_by_state']}".text.make(),
                                      "${data['order_by_phone']}".text.make(),
                                      "${data['order_by_phone']}".text.make(),
                                      "${data['order_by_postalCode']}"
                                          .text
                                          .make(),
                                    ],
                                  ),
                                  SizedBox(
                                    width: 130,
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.start,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        "Total Amount"
                                            .text
                                            .fontFamily(semibold)
                                            .make(),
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
                          children:
                              List.generate(data['orders'].lenght, (index) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                orderPlaceDetails(
                                    title1: data['orders'][index]['title'],
                                    title2: data['orders'][index]['tPrice'],
                                    d1: "${data['orders'][index]['qty']}x",
                                    d2: "Refundable"),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16),
                                  child: Container(
                                    width: 30,
                                    height: 20,
                                    color:
                                        Color(data['orders'][index]['color']),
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
                );
              }
            }));
  }
}
