import 'package:emart/consts/consts.dart';
import 'package:emart/controllers/product_controller.dart';
import 'package:emart/l10n/tr.dart';
import 'package:emart/services/shop_api.dart';
import 'package:emart/theme/ordbek.dart';
import 'package:emart/widgets_common/bg_widget.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'items_details.dart';
import 'package:emart/services/image_helper.dart';

/// Every product inside one section.
///
/// It reads the same catalogue stream as the shop and the section tab, so a
/// section always shows what its card counted.
class CategoryDetails extends StatefulWidget {
  final String? title;
  const CategoryDetails({Key? key, this.title}) : super(key: key);

  @override
  State<CategoryDetails> createState() => _CategoryDetailsState();
}

class _CategoryDetailsState extends State<CategoryDetails> {
  late Stream<List<Map<String, dynamic>>> _products;

  @override
  void initState() {
    super.initState();
    try {
      _products = ShopApi.products();
    } catch (e) {
      _products = Stream<List<Map<String, dynamic>>>.error(e);
    }
  }

  bool _inSection(Map<String, dynamic> p) {
    final String title = (widget.title ?? '').trim();
    final String sub = '${p['p_subcategory'] ?? p['sub'] ?? ''}'.trim();
    final String cat = '${p['p_category'] ?? ''}'.trim();
    return sub == title || cat == title;
  }

  @override
  Widget build(BuildContext context) {
    final ProductController controller = Get.put(ProductController());
    return bgWidget(
      Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(
            tr(widget.title ?? ''),
            style: Ordbek.title.copyWith(color: whiteColor, fontSize: 18),
          ),
        ),
        body: StreamBuilder<List<Map<String, dynamic>>>(
          stream: _products,
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation(whiteColor),
                ),
              );
            }
            final List<Map<String, dynamic>> data = snapshot.data!
                .where(_inSection)
                .toList();
            if (data.isEmpty) {
              return tr('No products found!')
                  .text
                  .color(whiteColor)
                  .makeCentered();
            }
            return GridView.builder(
              padding: const EdgeInsets.all(12),
              physics: const BouncingScrollPhysics(),
              itemCount: data.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisExtent: 280,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
              ),
              itemBuilder: (context, index) {
                final Map<String, dynamic> p = data[index];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    productImage(p, width: 150, height: 190, fit: BoxFit.cover),
                    8.heightBox,
                    Text(
                      '${p['p_name'] ?? p['name'] ?? ''}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Ordbek.caption.copyWith(
                        color: darkFontGrey,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    6.heightBox,
                    '${p['p_price'] ?? p['price'] ?? ''}'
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
                    .roundedSM
                    .outerShadowSm
                    .padding(const EdgeInsets.all(12))
                    .make()
                    .onTap(() {
                  if (signedInUser != null) {
                    controller.checkIfFav(p);
                  }
                  Get.to(() => ItemsDetails(
                        title: '${p['p_name'] ?? p['name'] ?? ''}',
                        data: p,
                      ));
                });
              },
            );
          },
        ),
      ),
    );
  }
}
