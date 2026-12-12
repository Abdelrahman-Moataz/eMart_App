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
class SimilarProducts extends StatelessWidget {
  final Map<String, dynamic> product;
  final String productId;

  const SimilarProducts({
    Key? key,
    required this.product,
    required this.productId,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: ShopApi.products(),
      builder: (BuildContext context,
          AsyncSnapshot<List<Map<String, dynamic>>> snapshot) {
        final List<Map<String, dynamic>> picks = similarProducts(
          <String, dynamic>{...product, '_id': productId},
          snapshot.data ?? const <Map<String, dynamic>>[],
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
      },
    );
  }

  Widget _card(BuildContext context, Map<String, dynamic> other) {
    final String name = '${other['p_name'] ?? ''}';
    return Column(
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
    )
        .box
        .white
        .margin(const EdgeInsets.symmetric(horizontal: 4))
        .roundedSM
        .padding(const EdgeInsets.all(8))
        .make()
        .onTap(() {
      Get.to(() => ItemsDetails(title: name, data: other));
    });
  }
}
