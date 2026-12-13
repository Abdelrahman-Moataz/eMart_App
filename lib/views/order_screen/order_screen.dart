import 'package:emart/l10n/tr.dart';
import 'package:emart/consts/consts.dart';
import 'package:emart/services/money.dart';
import 'package:emart/services/shop_api.dart';
import 'package:emart/theme/ordbek.dart';
import 'package:emart/views/order_screen/orders_details.dart';
import 'package:emart/widgets_common/ordbek_widgets.dart';
import 'package:emart/widgets_common/sign_in_required.dart';
import 'package:emart/services/doc.dart';

/// What the shopper ordered.
///
/// Order documents do not all carry the same fields: the app writes some, the
/// seeded ones carry others, and a field can be missing entirely. Every read
/// here goes through orderField, so a missing value is an absent value and
/// never a crash. An empty list and a refused read each say what they are.
class OrdersScreen extends StatelessWidget {
  const OrdersScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (!ShopApi.signedIn()) {
      return const SignInRequired(what: 'Your orders');
    }
    return Scaffold(
      backgroundColor: surfaceColor,
      appBar: AppBar(
        title: Text(tr('My order'), style: Ordbek.title.copyWith(fontSize: 18)),
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: ShopApi.orders(),
        builder: (BuildContext context,
            AsyncSnapshot<List<Map<String, dynamic>>> snapshot) {
          if (snapshot.hasError) {
            return EmptyState(
              icon: Icons.cloud_off_rounded,
              title: tr('The orders could not load'),
              subtitle: tr('Pull down to try again'),
            );
          }
          if (!snapshot.hasData) return const ListSkeleton(rows: 4);
          final List<Map<String, dynamic>> orders = snapshot.data!;
          if (orders.isEmpty) {
            return EmptyState(
              icon: Icons.receipt_long_outlined,
              title: tr('No orders yet!'),
              subtitle: tr('Orders land here as soon as you check out.'),
            );
          }
          return RefreshIndicator(
            color: brandColor,
            onRefresh: () async {
              await Future<void>.delayed(const Duration(milliseconds: 500));
            },
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 320),
              child: ListView.builder(
                key: const ValueKey<String>('orders'),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: orders.length,
                itemBuilder: (context, index) => _row(context, orders[index]),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _row(BuildContext context, Map<String, dynamic> order) {
    final String code = '${orderField(order, 'order_code', fallback: '')}';
    final String total = money(orderField(order, 'total_amount', fallback: 0));
    final String date = orderDate(order);
    final bool delivered = orderField(order, 'order_delivered') == true;
    final bool placed = orderField(order, 'order_placed') == true;
    // A return is the last thing that happened, so the row names it instead of
    // the state that came before it.
    final bool returned = orderField(order, 'order_returned') == true;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PressCard(
        onTap: () => Get.to(() => OrdersDetails(data: order)),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: brandSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.receipt_long_rounded,
                  color: brandColor, size: 20),
            ),
            12.widthBox,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    code.isEmpty ? tr('Order') : code,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Ordbek.body
                        .copyWith(color: inkColor, fontWeight: FontWeight.w700),
                  ),
                  4.heightBox,
                  Row(
                    children: [
                      const Icon(Icons.calendar_month_rounded,
                          color: fontGrey, size: 14),
                      6.widthBox,
                      Flexible(
                        child: Text(
                          date.isEmpty ? tr('No date') : date,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Ordbek.caption,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            10.widthBox,
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(total, style: Ordbek.price),
                // Only a flag that is actually set names a state. An order
                // that carries neither one says nothing, rather than
                // claiming to be "preparing" when it may already have
                // arrived.
                if (returned || delivered || placed) ...<Widget>[
                  4.heightBox,
                  Text(
                    returned
                        ? tr('Returned')
                        : (delivered ? tr('Delivered') : tr('Placed')),
                    style: Ordbek.caption.copyWith(
                      color: returned
                          ? redColor
                          : (delivered ? brandColor : fontGrey),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
