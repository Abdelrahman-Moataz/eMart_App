import 'dart:async';

import 'package:emart/l10n/tr.dart';
import 'package:emart/consts/consts.dart';
import 'package:emart/controllers/product_controller.dart';
import 'package:emart/services/money.dart';
import 'package:emart/theme/ordbek.dart';
import 'package:emart/views/chat_screen/chat_screen.dart';
import 'package:emart/widgets_common/our_button.dart';

import '../../consts/list.dart';
import 'package:emart/services/image_helper.dart';
import 'package:emart/services/product_fields.dart';
import 'package:emart/views/category_screen/product_reviews.dart';
import 'package:emart/views/category_screen/similar_products.dart';

class ItemsDetails extends StatefulWidget {
  final dynamic data;
  final String? title;
  const ItemsDetails({Key? key, required this.title, this.data})
      : super(key: key);

  @override
  State<ItemsDetails> createState() => _ItemsDetailsState();
}

class _ItemsDetailsState extends State<ItemsDetails> {
  final ScrollController _scroll = ScrollController();

  /// How far the page has scrolled, for the photo's slow drift.
  double _offset = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    // One controller serves every product screen, so a product opening on top
    // of another starts its own count at one instead of inheriting three.
    final dynamic raw = widget.data;
    final Map<String, dynamic> map = raw is DocumentSnapshot
        ? Map<String, dynamic>.from(raw.data() as Map)
        : Map<String, dynamic>.from(raw as Map);
    final String id = raw is DocumentSnapshot ? raw.id : '${map['_id'] ?? ''}';
    final ProductController controller = Get.put(ProductController());
    if (controller.productId != id) {
      controller.productId = id;
      // The reset touches observables, so it waits for the build that is
      // already running to finish; it lands before the next frame paints.
      Future<void>.microtask(controller.resetValues);
    }
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final double next = _scroll.offset;
    if ((next - _offset).abs() < 1) return;
    setState(() => _offset = next);
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // The page opens from a Firestore document or from a plain map; both are
    // read through the same two names the rest of the screen uses.
    final dynamic data = widget.data;
    final String? title = widget.title;
    var controller = Get.put(ProductController());

    // The page opens from a Firestore document, and also from the home grid
    // where the product is a plain map. Normalise once here.
    final Map<String, dynamic> product = data is DocumentSnapshot
        ? Map<String, dynamic>.from(data.data() as Map)
        : Map<String, dynamic>.from(data as Map);
    final String productId =
        data is DocumentSnapshot ? data.id : '${product['_id'] ?? ''}';

    // Price and stock arrive as numbers for the seeded products and as text for
    // the ones saved from the vendor screen. Read them once here, so no button
    // has to guess and no handler can throw on the shape it did not expect.
    final int unitPrice = productPrice(product);
    final int stock = productStock(product);
    final bool inStock = stock > 0;
    final String description = productDesc(product);
    final String sellerName = '${product['p_seller'] ?? ''}';
    final List<int> colors = productColors(data);

    return WillPopScope(
      onWillPop: () async {
        controller.resetValues();
        return true;
      },
      child: Scaffold(
        backgroundColor: surfaceColor,
        appBar: AppBar(
          backgroundColor: whiteColor,
          surfaceTintColor: whiteColor,
          elevation: 0,
          leading: IconButton(
            onPressed: () {
              controller.resetValues();
              Get.back();
            },
            icon: const Icon(Icons.arrow_back, color: inkColor),
          ),
          title: Text(
            '${title ?? ''}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Ordbek.title.copyWith(fontSize: 17),
          ),
          actions: [
            IconButton(
              onPressed: () {},
              icon: const Icon(Icons.ios_share_rounded, color: inkColor),
            ),
            Obx(() => IconButton(
                  onPressed: () {
                    if (controller.isFav.value) {
                      controller.removeFromWishList(productId, context);
                    } else {
                      controller.addToWishList(productId, context);
                    }
                  },
                  icon: Icon(
                    controller.isFav.value
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: controller.isFav.value ? redColor : inkColor,
                  ),
                )),
            4.widthBox,
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 28),
                children: [
                  /// the picture, on the same card shape as everything else
                  ClipRRect(
                    borderRadius: Ordbek.cardRadius,
                    child: SizedBox(
                      height: 330,
                      child: ClipRect(
                        // The card's photo grows into this frame, and drifts
                        // slower than the page so the screen has depth.
                        child: Hero(
                          tag: 'product-$productId',
                          child: OverflowBox(
                            alignment: AlignmentDirectional.topCenter,
                            minHeight: 0,
                            maxHeight: 400,
                            child: Transform.translate(
                              offset: Offset(0, _offset * 0.18),
                              child: SizedBox(
                                height: 400,
                                child: productImageCount(data) == 0
                                    ? imagePlaceholder(
                                        width: double.infinity,
                                        height: double.infinity)
                                    : VxSwiper.builder(
                                        autoPlay: true,
                                        height: 400,
                                        viewportFraction: 1.0,
                                        itemCount: productImageCount(data),
                                        itemBuilder: (context, index) =>
                                            productImage(
                                          data,
                                          index: index,
                                          width: double.infinity,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  14.heightBox,

                  /// name, rating, price and how many are left
                  Text(
                    '${title ?? ''}',
                    style: Ordbek.title.copyWith(fontSize: 20),
                  ),
                  10.heightBox,
                  ProductRating(
                    productId: productId,
                    vendorId: '${product['vendor_id']}',
                    fallback: double.tryParse('${product['p_rating'] ?? ''}'),
                  ),
                  12.heightBox,
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          productMoney(product),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Ordbek.price.copyWith(fontSize: 22),
                        ),
                      ),
                      10.widthBox,
                      _stockPill(inStock, stock),
                    ],
                  ),
                  16.heightBox,

                  /// who sells it, and the way to ask them something
                  Container(
                    padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 8, 10),
                    decoration: BoxDecoration(
                      color: whiteColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE7EAEC)),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: const Color(0x1A0E7C66),
                          child: Text(
                            sellerName.isEmpty ? '؟' : sellerName.characters.first,
                            style: Ordbek.caption.copyWith(
                              color: brandColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        10.widthBox,
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(tr('Sold by'), style: Ordbek.caption),
                              Text(
                                sellerName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Ordbek.body.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            Get.to(() => const ChatScreen(),
                                arguments: [
                                  product['p_seller'],
                                  product['vendor_id']
                                ]);
                          },
                          child: Text(
                            tr('Contact'),
                            style: Ordbek.caption.copyWith(
                              color: brandColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  14.heightBox,

                  /// colour and quantity, in one card
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: whiteColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE7EAEC)),
                    ),
                    child: Obx(
                      () => Column(
                        children: [
                          // A product with no colour options shows no colour row
                          // at all: an empty row holding only the label reads as
                          // a broken screen and gives nothing to tap.
                          if (colors.isNotEmpty)
                            Row(
                              children: [
                                SizedBox(
                                  width: 100,
                                  child: Text(tr('Color: '),
                                      style: Ordbek.caption),
                                ),
                                Expanded(
                                  child: Row(
                                    children: List.generate(
                                      colors.length,
                                      (index) => Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          VxBox()
                                              .size(36, 36)
                                              .roundedFull
                                              .color(Color(colors[index])
                                                  .withOpacity(1.0))
                                              .margin(const EdgeInsets
                                                  .symmetric(horizontal: 4))
                                              .make()
                                              .onTap(() {
                                            controller.changeColorIndex(index);
                                          }),
                                          Visibility(
                                            visible: index ==
                                                controller.colorIndex.value,
                                            child: const Icon(Icons.done,
                                                color: Colors.white, size: 18),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          Row(
                            children: [
                              SizedBox(
                                width: 100,
                                child: Text(tr('Quantity: '),
                                    style: Ordbek.caption),
                              ),
                              const Spacer(),
                              _stepButton(
                                Icons.remove_rounded,
                                inStock
                                    ? () => controller.decreaseQuantity()
                                    : null,
                              ),
                              SizedBox(
                                width: 44,
                                child: Text(
                                  '${controller.quantity.value}',
                                  textAlign: TextAlign.center,
                                  style: Ordbek.body.copyWith(
                                      fontWeight: FontWeight.w700),
                                ),
                              ),
                              _stepButton(
                                Icons.add_rounded,
                                inStock
                                    ? () => controller
                                        .increaseQuantity(stock)
                                    : null,
                              ),
                            ],
                          ),
                          10.heightBox,
                          const Divider(height: 1, color: Color(0xFFEDEFF1)),
                          10.heightBox,
                          Row(
                            children: [
                              Text(tr('Total: '), style: Ordbek.caption),
                              const Spacer(),
                              Text(
                                money(unitPrice * controller.quantity.value),
                                style: Ordbek.price.copyWith(fontSize: 18),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  /// the description, only when the product has one
                  if (description.isNotEmpty) ...[
                    20.heightBox,
                    Text(tr('Description'),
                        style: Ordbek.title.copyWith(fontSize: 17)),
                    8.heightBox,
                    Text(description, style: Ordbek.body),
                  ],

                  /// what shoppers wrote
                  20.heightBox,
                  ProductReviews(productId: productId),

                  /// products from the same shelf, by price
                  SimilarProducts(product: product, productId: productId),
                ],
              ),
            ),

            /// the one action on the page, honest about stock
            _AddToCartBar(
              inStock: inStock,
              total: money(unitPrice * controller.quantity.value),
              onAdd: () {
                controller.addToCart(
                  color: colors.isEmpty
                      ? null
                      : colors[controller.colorIndex.value
                          .clamp(0, colors.length - 1)],
                  context: context,
                  vendorId: product['vendor_id'],
                  img: productImageUrl(data) ?? '',
                  qty: controller.quantity.value,
                  sellerName: product['p_name'],
                  title: product['p_name'],
                  tPrice: unitPrice * controller.quantity.value,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  /// Says how many are left, or that there are none, in Arabic either way.
  Widget _stockPill(bool inStock, int stock) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: inStock ? const Color(0x1A0E7C66) : const Color(0x1AE53935),
        borderRadius: Ordbek.pillRadius,
      ),
      child: Text(
        inStock ? '${tr('In stock')}: $stock' : tr('Out of stock'),
        style: Ordbek.caption.copyWith(
          color: inStock ? brandColor : redColor,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _stepButton(IconData icon, VoidCallback? onTap) {
    final bool live = onTap != null;
    return Material(
      color: live ? const Color(0xFFF1F4F5) : const Color(0xFFF7F8F9),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 34,
          height: 34,
          child: Icon(icon,
              size: 18, color: live ? inkColor : const Color(0xFFB6BEC3)),
        ),
      ),
    );
  }
}

/// The one action on the page. It says what happened for a moment, then goes
/// back to inviting the next tap, and it never pretends to work with no stock.
class _AddToCartBar extends StatefulWidget {
  const _AddToCartBar({
    required this.inStock,
    required this.onAdd,
    required this.total,
  });

  final bool inStock;
  final VoidCallback onAdd;

  /// What the basket will cost, so the action states its own price.
  final String total;

  @override
  State<_AddToCartBar> createState() => _AddToCartBarState();
}

class _AddToCartBarState extends State<_AddToCartBar> {
  bool _added = false;
  Timer? _reset;

  @override
  void dispose() {
    _reset?.cancel();
    super.dispose();
  }

  void _press() {
    if (!widget.inStock) return;
    // The bar answers the tap first; the write happens behind it and can never
    // leave the screen stuck or throw in the shopper's face.
    setState(() => _added = true);
    try {
      widget.onAdd();
    } catch (_) {
      // The controller reports its own failure; the bar still says what it did.
    }
    _reset?.cancel();
    _reset = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _added = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool live = widget.inStock;
    return Container(
      decoration: const BoxDecoration(
        color: whiteColor,
        border: Border(top: BorderSide(color: Color(0xFFEDEFF1))),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 4),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 12),
          child: SizedBox(
            width: double.infinity,
            height: 58,
            child: DecoratedBox(
              // The one action the screen exists for: full width, tall, on the
              // brand gradient, with a shadow that lifts it off the page.
              decoration: BoxDecoration(
                gradient: live
                    ? (_added
                        ? const LinearGradient(
                            begin: AlignmentDirectional.topStart,
                            end: AlignmentDirectional.bottomEnd,
                            colors: [brandDark, Color(0xFF073F35)],
                          )
                        : Ordbek.brandGradient)
                    : null,
                color: live ? null : const Color(0xFFEDEFF1),
                borderRadius: Ordbek.pillRadius,
                boxShadow: live
                    ? const [
                        BoxShadow(
                          color: Color(0x400E7C66),
                          blurRadius: 22,
                          offset: Offset(0, 8),
                        ),
                      ]
                    : null,
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: Ordbek.pillRadius,
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: live ? _press : null,
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 240),
                      transitionBuilder: (Widget child, Animation<double> a) =>
                          ScaleTransition(
                        scale: Tween<double>(begin: 0.82, end: 1).animate(
                          CurvedAnimation(parent: a, curve: Curves.easeOutBack),
                        ),
                        child: FadeTransition(opacity: a, child: child),
                      ),
                      child: _added
                          ? Row(
                              key: const ValueKey<String>('added'),
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.check_circle_rounded,
                                    color: whiteColor, size: 22),
                                10.widthBox,
                                Text(
                                  tr('Added to cart'),
                                  style: const TextStyle(
                                    fontFamily: Ordbek.font,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: whiteColor,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ],
                            )
                          : Row(
                              key: const ValueKey<String>('idle'),
                              children: [
                                const SizedBox(width: 4),
                                Icon(
                                  live
                                      ? Icons.shopping_bag_rounded
                                      : Icons.remove_shopping_cart_rounded,
                                  color: live ? whiteColor : fontGrey,
                                  size: 20,
                                ),
                                10.widthBox,
                                Flexible(
                                  child: Text(
                                    live
                                        ? tr('Add to cart')
                                        : tr('Out of stock'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: Ordbek.font,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.2,
                                      color: live ? whiteColor : fontGrey,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                if (live)
                                  Text(
                                    widget.total,
                                    maxLines: 1,
                                    style: const TextStyle(
                                      fontFamily: Ordbek.font,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: whiteColor,
                                    ),
                                  ),
                                const SizedBox(width: 4),
                              ],
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
