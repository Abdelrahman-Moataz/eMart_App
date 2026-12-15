import 'package:emart/l10n/tr.dart';
import 'package:emart/consts/consts.dart';
import 'package:emart/theme/ordbek.dart';
import 'package:emart/services/doc.dart';
import 'package:emart/services/money.dart';
import 'package:emart/services/product_fields.dart';
import 'package:emart/widgets_common/ordbek_widgets.dart';

import 'components/order_place_details.dart';
import 'components/order_status.dart';
import 'components/order_status_timeline.dart';
import 'invoice_screen.dart';

/// One order, in full.
///
/// Order documents do not share a shape: the app writes some, the seeded ones
/// carry others, and a field can be missing entirely. Reading one field at a
/// time with `order['field']` threw "field does not exist within the
/// DocumentSnapshotPlatform" and took the screen down, which is what the
/// shopper saw when they tapped an order. Every read here goes through the
/// tolerant readers in services/doc.dart, so a missing field, a date stored as
/// text, a price stored as text or an empty item list renders as absent or
/// empty instead of throwing.
class OrdersDetails extends StatelessWidget {
  final dynamic data;

  const OrdersDetails({Key? key, this.data}) : super(key: key);

  /// Which stage the order is at: the first one that has not happened yet.
  /// -1 when every stage is done.
  int _currentStage(dynamic order) {
    const List<String> keys = <String>[
      'order_placed',
      'order_confirmed',
      'order_on_delivery',
      'order_delivered',
    ];
    for (int i = 0; i < keys.length; i++) {
      if (!docFlag(order, keys[i])) return i;
    }
    return -1;
  }

  @override
  Widget build(BuildContext context) {
    final Map<String, dynamic>? order = docData(data);
    return Scaffold(
      backgroundColor: whiteColor,
      appBar: AppBar(
        title: tr("Order Details")
            .text
            .fontFamily(semibold)
            .color(darkFontGrey)
            .make(),
      ),
      body: order == null
          ? EmptyState(
              icon: Icons.receipt_long_outlined,
              title: tr('This order could not be read'),
              subtitle: tr('Go back and open it again'),
            )
          : _body(order),
    );
  }

  Widget _body(Map<String, dynamic> order) {
    final List<Map<String, dynamic>> items = docMaps(order, 'orders');
    final String date = orderDate(order);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          children: [
            // The invoice: the whole order itemised, and a PDF he can keep.
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                onPressed: () => Get.to(() => InvoiceScreen(order: order)),
                icon: Icon(Icons.receipt_long_rounded, size: 18, color: brandColor),
                label: Text(tr('Invoice'),
                    style: Ordbek.caption.copyWith(
                        color: brandColor, fontWeight: FontWeight.w700)),
              ),
            ),
            OrderStatusTimeline(stages: <OrderStage>[
              OrderStage(
                title: tr('Placed'),
                icon: Icons.receipt_long_rounded,
                done: docFlag(order, 'order_placed'),
                current: _currentStage(order) == 0,
              ),
              OrderStage(
                title: tr('Confirmed'),
                icon: Icons.thumb_up_alt_rounded,
                done: docFlag(order, 'order_confirmed'),
                current: _currentStage(order) == 1,
              ),
              OrderStage(
                title: tr('On delivery'),
                icon: Icons.local_shipping_rounded,
                done: docFlag(order, 'order_on_delivery'),
                current: _currentStage(order) == 2,
              ),
              OrderStage(
                title: tr('Delivered'),
                icon: Icons.done_all_rounded,
                done: docFlag(order, 'order_delivered'),
                current: _currentStage(order) == 3,
              ),
            ]),
            if (docFlag(order, 'order_returned'))
              orderStatus(
                color: redColor,
                icon: Icons.assignment_return,
                title: tr('Returned'),
                showDone: true,
              ),
            const Divider(),
            10.heightBox,
            Column(
              children: [
                orderPlaceDetails(
                    d1: docText(order, 'order_code', fallback: tr('No code')),
                    d2: docText(order, 'shipping_method',
                        fallback: tr('Not set')),
                    title1: tr('Order Code'),
                    title2: tr('Shipping method')),
                orderPlaceDetails(
                    d1: date.isEmpty ? tr('No date') : date,
                    d2: docText(order, 'payment_method',
                        fallback: cashOnDelivery),
                    title1: tr('Order Date'),
                    title2: tr('Payment method')),
                orderPlaceDetails(
                    d1: docText(order, 'payment_status',
                        fallback: paymentStatusUnpaid),
                    d2: _deliveryStatus(order),
                    title1: tr('Payment Status'),
                    title2: tr('Delivery Status')),
                _address(order),
              ],
            ).box.outerShadowSm.white.make(),
            const Divider(),
            10.heightBox,
            tr('Order Product')
                .text
                .size(16)
                .color(darkFontGrey)
                .fontFamily(semibold)
                .makeCentered(),
            10.heightBox,
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 18),
                child: tr('No products in this order')
                    .text
                    .color(darkFontGrey)
                    .makeCentered(),
              )
            else
              ListView(
                physics: const NeverScrollableScrollPhysics(),
                shrinkWrap: true,
                children: List<Widget>.generate(items.length, (int index) {
                  final Map<String, dynamic> item = items[index];
                  final dynamic color = docField(item, 'color');
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      orderPlaceDetails(
                          title1: docText(item, 'title',
                              fallback: tr('Product')),
                          title2: money(docField(item, 'tPrice', fallback: 0)),
                          d1: '${docField(item, 'qty', fallback: 1)}x',
                          d2: tr('Refundable')),
                      // A product sold without a colour has none to show, and
                      // Color(null) would throw and take the whole screen down.
                      if (color is int)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Container(
                            width: 30,
                            height: 20,
                            color: Color(color),
                          ),
                        ),
                      const Divider(),
                    ],
                  );
                }),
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

  /// Only a flag that is set names a state; an order carrying none says so.
  String _deliveryStatus(Map<String, dynamic> order) {
    // A return is the last thing that happened to the order, so it is the state
    // the header names, whatever came before it.
    if (docFlag(order, 'order_returned')) return tr('Returned');
    if (docFlag(order, 'order_delivered')) return tr('Delivered');
    if (docFlag(order, 'order_on_delivery')) return tr('On delivery');
    if (docFlag(order, 'order_placed')) return tr('Placed');
    return tr('Not set');
  }

  Widget _address(Map<String, dynamic> order) {
    final List<String> lines = <String>[
      docText(order, 'order_by_name'),
      docText(order, 'order_by_email'),
      docText(order, 'order_by_address'),
      docText(order, 'order_by_city'),
      docText(order, 'order_by_state'),
      docText(order, 'order_by_phone'),
      docText(order, 'order_by_postalCode'),
    ].where((String line) => line.isNotEmpty).toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              tr("Shipping Address").text.fontFamily(semibold).make(),
              if (lines.isEmpty)
                tr('Not set').text.make()
              else
                for (final String line in lines)
                  Text(
                    line,
                    // A Latin address inside an Arabic page reads backwards
                    // ("Nile Street, Apt 4 12") unless its own direction is
                    // stated. Arabic lines keep the page's direction.
                    textDirection: _lineDirection(line),
                    style: TextStyle(color: darkFontGrey),
                  ),
            ],
          ),
          SizedBox(
            width: 130,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                tr("Total Amount").text.fontFamily(semibold).make(),
                // The page's own direction, exactly as the orders list draws
                // the same amount: forcing left-to-right here put the
                // currency before the number.
                money(docField(order, 'total_amount', fallback: 0))
                    .text
                    .color(redColor)
                    .fontFamily(bold)
                    .make(),
                if (moneyValue(docField(order, 'delivery_fee') ?? 0) > 0)
                  Text(
                    '${tr('Delivery')} ${money(docField(order, 'delivery_fee'))}',
                    style: Ordbek.caption.copyWith(fontSize: 11),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Latin and numeric lines read left to right; Arabic lines right to left.
TextDirection _lineDirection(String text) {
  final bool hasArabic = RegExp(r'[\u0600-\u06FF]').hasMatch(text);
  return hasArabic ? TextDirection.rtl : TextDirection.ltr;
}
