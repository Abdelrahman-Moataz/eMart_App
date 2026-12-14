import 'package:emart/l10n/tr.dart';
import 'package:emart/consts/consts.dart';
import 'package:emart/widgets_common/ordbek_widgets.dart';
import 'package:emart/services/image_helper.dart';
import 'package:emart/controllers/cart_controller.dart';
import 'package:emart/services/firestore_services.dart';
import 'package:emart/views/cart_screen/shipping_screen.dart';
import 'package:emart/widgets_common/loading_indecator.dart';
import 'package:emart/widgets_common/our_button.dart';
import 'package:emart/widgets_common/sign_in_required.dart';
import 'package:emart/services/doc.dart';
import 'package:emart/services/money.dart';
import 'package:emart/services/product_fields.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (currentUser == null) {
      return const SignInRequired(what: 'Your cart');
    }
    var controller = Get.put(CartController());

    return Scaffold(
        backgroundColor: whiteColor,
        bottomNavigationBar: SizedBox(
            height: 50,
            child: ourButton(
                onPress: () {
                  Get.to(() => const ShippingDetails());
                },
                color: redColor,
                textColor: whiteColor,
                title: tr("Proceed to shipping"))),
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: tr("Shopping cart")
              .text
              .color(darkFontGrey)
              .fontFamily(semibold)
              .make(),
        ),
        body: StreamBuilder(
          stream: FireStoreServices.getCart(currentUser!.uid),
          builder:
              (BuildContext context,
                  AsyncSnapshot<List<Map<String, dynamic>>> snapshot) {
            if (snapshot.hasError) {
              return LoadFailed(error: snapshot.error);
            }
            if (!snapshot.hasData) {
              return Center(
                child: loadingIndicator(),
              );
            } else if (snapshot.data!.isEmpty) {
              return Center(
                child: tr("Cart is Empty").text.color(darkFontGrey).make(),
              );
            } else {
              var data = snapshot.data!;
              controller.calculate(data);
              controller.productSnapshot = data;

              return Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  children: [
                    Expanded(
                      child: ListView.builder(
                          itemCount: data.length,
                          itemBuilder: (BuildContext context, int index) {
                            return ListTile(
                              leading: productImage(
                                <String, dynamic>{
                                  'p_imgs': <dynamic>[
                                    docField(data[index], 'img')
                                  ]
                                },
                                width: 80,
                                height: 80,
                              ),
                              title:
                                  "${docText(data[index], 'title', fallback: tr('Product'))} ( x${docField(data[index], 'qty', fallback: 1)} )"
                                      .text
                                      .fontFamily(semibold)
                                      .size(16)
                                      .make(),
                              subtitle: money(cartPrice(data[index]))
                                  .text
                                  .color(redColor)
                                  .fontFamily(semibold)
                                  .make(),
                              trailing: const Icon(
                                Icons.delete,
                                color: redColor,
                              ).onTap(() {
                                FireStoreServices.deleteDocument(
                                    '${data[index]['_id']}');
                              }),
                            );
                          }),
                    ),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        "Total price"
                            .text
                            .fontFamily(semibold)
                            .color(darkFontGrey)
                            .make(),
                        Obx(
                          () => "${controller.totalP.value}"
                              .numCurrency
                              .text
                              .fontFamily(semibold)
                              .color(redColor)
                              .make(),
                        )
                      ],
                    )
                        .box
                        .padding(const EdgeInsets.all(12))
                        .color(lightGolden)
                        .width(context.screenWidth - 60)
                        .roundedSM
                        .make(),

                    10.heightBox,

                    // SizedBox(width: context.screenWidth - 60,
                    //     child: ourButton(onPress: (){}, color: redColor, textColor: whiteColor, title: tr("Proceed to shipping"))
                    // )
                  ],
                ),
              );
            }
          },
        ));
  }
}
