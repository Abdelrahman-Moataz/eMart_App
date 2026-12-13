import 'dart:async';

import 'package:emart/consts/consts.dart';
import 'package:emart/l10n/tr.dart';
import 'package:emart/services/image_helper.dart';
import 'package:emart/services/money.dart';
import 'package:emart/services/shop_api.dart';
import 'package:emart/services/similar_products.dart';
import 'package:emart/theme/ordbek.dart';
import 'package:emart/widgets_common/ordbek_widgets.dart';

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
/// empty row and opened nothing. While the first answer is on its way the row
/// shows the same skeleton the home feed uses, so it never looks broken.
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
    final List<Map<String, dynamic>> shelf =
        _items ?? const <Map<String, dynamic>>[];
    final List<Map<String, dynamic>> picks = similarProducts(
      <String, dynamic>{...widget.product, '_id': widget.productId},
      shelf,
    );
    if (_items != null && picks.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        22.heightBox,
        Text(tr('Products You also May Like'),
            style: Ordbek.title.copyWith(fontSize: 17)),
        10.heightBox,
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 320),
          switchInCurve: Curves.easeOutCubic,
          transitionBuilder: (Widget child, Animation<double> a) => FadeTransition(
            opacity: a,
            child: SlideTransition(
              position:
                  Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero)
                      .animate(a),
              child: child,
            ),
          ),
          child: _items == null ? _loadingRow() : _row(picks),
        ),
      ],
    );
  }

  Widget _loadingRow() {
    return SizedBox(
      key: const ValueKey<String>('loading'),
      height: 236,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: 4),
        itemCount: 3,
        separatorBuilder: (_, __) => 12.widthBox,
        itemBuilder: (_, __) =>
            const SizedBox(width: 150, child: ProductCardSkeleton()),
      ),
    );
  }

  Widget _row(List<Map<String, dynamic>> picks) {
    return SizedBox(
      key: const ValueKey<String>('ready'),
      height: 236,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(vertical: 4),
        itemCount: picks.length,
        separatorBuilder: (_, __) => 12.widthBox,
        itemBuilder: (context, i) => SizedBox(
          width: 150,
          child: _card(context, picks[i]),
        ),
      ),
    );
  }

  Widget _card(BuildContext context, Map<String, dynamic> other) {
    final String name = '${other['p_name'] ?? ''}';
    final String id = '${other['_id'] ?? ''}';
    final String key = id.isEmpty ? name : id;
    return Material(
      key: ValueKey<String>(key),
      color: whiteColor,
      borderRadius: Ordbek.cardRadius,
      clipBehavior: Clip.antiAlias,
      // A plain opaque gesture on the whole card, so every pixel of it is the
      // target: a ripple inside a clipped Material was losing the tap to the
      // row's own scroll.
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        // preventDuplicates is the whole fix: from a product screen the
        // unnamed route already reads /ItemsDetails, so GetX refused the push
        // and the shelf card did nothing at all.
        onTap: () => Get.to(
          () => ItemsDetails(title: name, data: other),
          preventDuplicates: false,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Hero(
                tag: 'product-$key',
                child: SizedBox(
                  width: double.infinity,
                  child: productImage(other,
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Ordbek.body.copyWith(
                      color: inkColor,
                      fontWeight: FontWeight.w500,
                      fontSize: 13,
                    ),
                  ),
                  6.heightBox,
                  Text(
                    productMoney(other),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Ordbek.price.copyWith(fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
