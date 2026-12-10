import 'package:emart/l10n/tr.dart';
import 'package:emart/consts/consts.dart';
import 'package:emart/controllers/product_controller.dart';
import 'package:emart/views/chat_screen/chat_screen.dart';
import 'package:emart/widgets_common/our_button.dart';

import '../../consts/list.dart';
import 'package:emart/services/image_helper.dart';

class ItemsDetails extends StatelessWidget {
  final dynamic data;
  final String? title;
  const ItemsDetails({Key? key, required this.title, this.data})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    var controller = Get.put(ProductController());

    // The page opens from a Firestore document, and also from the home grid
    // where the product is a plain map. Normalise once here.
    final Map<String, dynamic> product = data is DocumentSnapshot
        ? Map<String, dynamic>.from(data.data() as Map)
        : Map<String, dynamic>.from(data as Map);
    final String productId =
        data is DocumentSnapshot ? data.id : '${product['_id'] ?? ''}';

    return WillPopScope(
      onWillPop: () async {
        controller.resetValues();
        return true;
      },
      child: Scaffold(
        backgroundColor: whiteColor,
        appBar: AppBar(
          leading: IconButton(
            onPressed: () {
              controller.resetValues();
              Get.back();
            },
            icon: const Icon(Icons.arrow_back),
          ),
          title: title!.text.color(darkFontGrey).fontFamily(bold).make(),
          actions: [
            IconButton(
                onPressed: () {},
                icon: const Icon(
                  Icons.share,
                )),
            Obx(
                ()=> IconButton(
                  onPressed: () {
                    if(controller.isFav.value){
                      controller.removeFromWishList(productId,context);
                    }else{
                      controller.addToWishList(productId,context);
                    }
                  },
                  icon:  Icon(
                    Icons.favorite_outlined,
                    color: controller.isFav.value ? redColor : darkFontGrey,
                  )),
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ///swiper section
                      productImageCount(data) == 0
                          ? imagePlaceholder(
                              width: double.infinity, height: 350)
                          : VxSwiper.builder(
                              autoPlay: true,
                              height: 350,
                              itemCount: productImageCount(data),
                              aspectRatio: 16 / 9,
                              viewportFraction: 1.0,
                              itemBuilder: (context, index) {
                                return productImage(
                                  data,
                                  index: index,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                );
                              },
                            ),

                      10.heightBox,

                      /// title and details section

                      title!.text
                          .size(16)
                          .color(darkFontGrey)
                          .fontFamily(semibold)
                          .make(),
                      10.heightBox,

                      /// rating

                      VxRating(
                        isSelectable: false,
                        value: double.tryParse('${product['p_rating'] ?? ''}') ?? 0,
                        onRatingUpdate: (value) {},
                        normalColor: textfieldGrey,
                        selectionColor: golden,
                        count: 5,
                        size: 25,
                        maxRating: 5,
                      ),
                      10.heightBox,

                      "${product['p_price']}"
                          .numCurrency
                          .text
                          .color(redColor)
                          .fontFamily(bold)
                          .size(18)
                          .make(),
                      10.heightBox,

                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                tr("Seller").text.white.fontFamily(semibold).make(),
                                5.heightBox,
                                "${product['p_seller']}"
                                    .text
                                    .fontFamily(semibold)
                                    .color(darkFontGrey)
                                    .size(16)
                                    .make(),
                              ],
                            ),
                          ),
                          const CircleAvatar(
                            backgroundColor: Colors.white,
                            child: Icon(
                              Icons.message_rounded,
                              color: darkFontGrey,
                            ),
                          ).onTap(() {
                            Get.to(()=>const ChatScreen(),
                            arguments: [product['p_seller'],product['vendor_id']],
                            );
                          })
                        ],
                      )
                          .box
                          .height(60)
                          .padding(const EdgeInsets.symmetric(horizontal: 16))
                          .color(textfieldGrey)
                          .make(),

                      ///Color section

                      20.heightBox,
                      Obx(
                        () => Column(
                          children: [
                            Row(
                              children: [
                                SizedBox(
                                  width: 100,
                                  child: tr("Color: ")
                                      .text
                                      .color(textfieldGrey)
                                      .make(),
                                ),
                                Row(
                                  children: List.generate(
                                      productColors(data).length,
                                      (index) => Stack(
                                            alignment: Alignment.center,
                                            children: [
                                              VxBox()
                                                  .size(40, 40)
                                                  .roundedFull
                                                  .color(Color(productColors(
                                                          data)[index])
                                                      .withOpacity(1.0))
                                                  .margin(const EdgeInsets
                                                      .symmetric(horizontal: 4))
                                                  .make()
                                                  .onTap(() {
                                                controller
                                                    .changeColorIndex(index);
                                              }),
                                              Visibility(
                                                visible: index ==
                                                    controller.colorIndex.value,
                                                child: const Icon(
                                                  Icons.done,
                                                  color: Colors.white,
                                                ),
                                              )
                                            ],
                                          )),
                                ),
                              ],
                            ).box.padding(const EdgeInsets.all(8)).make(),

                            /// quantity section

                            Row(
                              children: [
                                SizedBox(
                                  width: 100,
                                  child: tr("Quantity: ")
                                      .text
                                      .color(textfieldGrey)
                                      .make(),
                                ),
                                Obx(
                                  () => Row(children: [
                                    IconButton(
                                        onPressed: () {
                                          controller.decreaseQuantity();
                                          controller.calculatingTotalPrice(
                                              int.parse(product['p_price']));
                                        },
                                        icon: const Icon(Icons.remove)),
                                    controller.quantity.value.text
                                        .size(16)
                                        .color(darkFontGrey)
                                        .fontFamily(bold)
                                        .make(),
                                    IconButton(
                                        onPressed: () {
                                          controller.increaseQuantity(
                                              int.parse(data["p_quantity"]));
                                          controller.calculatingTotalPrice(
                                              int.parse(product['p_price']));
                                        },
                                        icon: const Icon(Icons.add)),
                                    10.widthBox,
                                    "(${product['p_quantity']} available)"
                                        .text
                                        .color(textfieldGrey)
                                        .make(),
                                  ]),
                                ),
                              ],
                            ).box.padding(const EdgeInsets.all(8)).make(),

                            ///total row

                            Row(
                              children: [
                                SizedBox(
                                  width: 100,
                                  child: tr("Total: ")
                                      .text
                                      .color(textfieldGrey)
                                      .make(),
                                ),
                                "${controller.totalPrice.value}"
                                    .numCurrency
                                    .text
                                    .color(redColor)
                                    .size(16)
                                    .fontFamily(bold)
                                    .make(),
                              ],
                            ).box.padding(const EdgeInsets.all(8)).make(),
                          ],
                        ).box.white.shadowSm.make(),
                      ),

                      ///Description section

                      10.heightBox,
                      "Description"
                          .text
                          .color(darkFontGrey)
                          .fontFamily(semibold)
                          .make(),
                      10.heightBox,
                      "${product['p_desc']}".text.color(darkFontGrey).make(),

                      20.heightBox,

                      /// product you may like

                      productsYouMayLike.text
                          .fontFamily(bold)
                          .size(16)
                          .color(darkFontGrey)
                          .make(),
                      10.heightBox,

                      /// i copied this widget from home screen featured products

                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: List.generate(
                            6,
                            (index) => Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Image.asset(
                                  imgP1,
                                  width: 150,
                                  fit: BoxFit.cover,
                                ),
                                10.heightBox,
                                "LapTop 4GB/64GB"
                                    .text
                                    .fontFamily(semibold)
                                    .color(darkFontGrey)
                                    .make(),
                                10.heightBox,
                                "EG 600"
                                    .text
                                    .color(redColor)
                                    .fontFamily(bold)
                                    .size(16)
                                    .make(),
                              ],
                            )
                                .box
                                .white
                                .margin(
                                    const EdgeInsets.symmetric(horizontal: 4))
                                .roundedSM
                                .padding(const EdgeInsets.all(8))
                                .make(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SizedBox(
                width: double.infinity,
                height: 60,
                child: ourButton(
                    onPress: () {
                      if(controller.quantity.value > 0){
                        controller.addToCart(
                            color: productColors(data).isEmpty
                                ? null
                                : productColors(data)[controller
                                    .colorIndex.value
                                    .clamp(0, productColors(data).length - 1)],
                            context: context,
                            vendorId: product['vendor_id'],
                            img: productImageUrl(data) ?? '',
                            qty: controller.quantity.value,
                            sellerName: product['p_name'],
                            title: product['p_name'],
                            tPrice: controller.totalPrice.value);
                        VxToast.show(context, msg: tr("Added to cart"));
                      }else{
                        VxToast.show(context, msg: tr("Minimum 1 product is required"));
                      }
                    },
                    color: redColor,
                    textColor: whiteColor,
                    title: tr("Add to cart"))),
          ],
        ),
      ),
    );
  }
}
