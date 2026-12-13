import 'dart:async';

import 'package:emart/consts/consts.dart';
import 'package:emart/l10n/tr.dart';
import 'package:emart/services/image_helper.dart';
import 'package:emart/services/product_fields.dart';
import 'package:emart/services/shop_api.dart';
import 'package:emart/services/similar_products.dart';
import 'items_details.dart';

/// "Products you may also like", filled from the shop itself.
///
/// The shelf is the product's subcategory, ordered by how close the price is;
/// see similarProducts for why category alone is not enough. Draws nothing at
/// all when the product has no neighbours, so the heading never sits above an
/// empty row.
///
/// The shop is listened to once, when the shelf appears, and the last answer is
/// kept. Asking for a fresh stream on every rebuild used to drop the shelf back
/// to "nothing to show" for a frame, so a tap that landed in that frame hit an
/// empty row and opened nothing.
class SimilarProducts extends StatefulWidget {
  final Map<String, dynamic> product;
  final String productId;

  const SimilarProducts({
    Key? key,
    required this.product,
    required this.productId,
  }) : super(key: key);

  @override
  State<SimilarProducts> createState() => _SimilarProductsState();
}

class _SimilarProductsState extends State<SimilarProducts> {
  StreamSubscription<List<Map<String, dynamic>>>? _sub;

  /// Null until the shop has answered once; empty when it has none.
  List<Map<String, dynamic>>? _items;

  @override
  void initState() {
    super.initState();
    _listen();
  }

  void _listen() {
    _sub = ShopApi.products().listen(
      (List<Map<String, dynamic>> list) {
        if (mounted) setState(() => _items = list);
      },
      onError: (Object _) {
        if (mounted && _items == null) {
          setState(() => _items = const <Map<String, dynamic>>[]);
        }
      },
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> shelf = _items ?? const <Map<String, dynamic>>[];
    final List<Map<String, dynamic>> picks = similarProducts(
      <String, dynamic>{...widget.product, '_id': widget.productId},
      shelf,
    );
    if (picks.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        20.heightBox,
        tr('Products You also May Like')
            .text
            .fontFamily(bold)
            .size(16)
            .color(darkFontGrey)
            .make(),
        10.heightBox,
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: picks
                .map((Map<String, dynamic> other) => _card(context, other))
                .toList(),
          ),
        ),
      ],
    );
  }

  Widget _card(BuildContext context, Map<String, dynamic> other) {
    final String name = '${other['p_name'] ?? ''}';
    final String id = '${other['_id'] ?? ''}';
    return Padding(
      // A keyed card survives a new answer from the shop, so a rebuild in the
      // middle of a tap cannot pull the card out from under the finger.
      key: ValueKey<String>(id.isEmpty ? name : id),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Get.to(() => ItemsDetails(title: name, data: other)),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                productImage(other, width: 150, height: 120, fit: BoxFit.cover),
                10.heightBox,
                SizedBox(
                  width: 150,
                  child: name.text
                      .fontFamily(semibold)
                      .color(darkFontGrey)
                      .maxLines(1)
                      .make(),
                ),
                6.heightBox,
                '${productPrice(other)}'
                    .numCurrency
                    .text
                    .color(redColor)
                    .fontFamily(bold)
                    .size(16)
                    .make(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
