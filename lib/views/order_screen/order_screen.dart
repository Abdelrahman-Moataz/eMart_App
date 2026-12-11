import 'package:emart/l10n/tr.dart';
import 'package:emart/consts/consts.dart';
import 'package:emart/widgets_common/ordbek_widgets.dart';
import 'package:emart/services/firestore_services.dart';
import 'package:emart/views/order_screen/orders_details.dart';
import 'package:emart/widgets_common/loading_indecator.dart';
import 'package:emart/widgets_common/sign_in_required.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (auth.currentUser == null) {
      return const SignInRequired(what: 'Your orders');
    }
    return Scaffold(
      backgroundColor: whiteColor,
      appBar: AppBar(
        title: "My order".text.color(darkFontGrey).fontFamily(semibold).make(),
      ),
      body: StreamBuilder(
        stream: FireStoreServices.getAllOrders(),
        builder: (BuildContext context, AsyncSnapshot<QuerySnapshot> snapshot) {
          if (snapshot.hasError) {
              return LoadFailed(error: snapshot.error);
            }
            if (!snapshot.hasData) {
            return Center(
              child: loadingIndicator(),
            );
          } else if (snapshot.data!.docs.isEmpty) {
            return tr("No orders yet!").text.color(darkFontGrey).makeCentered();
          } else {
            var data = snapshot.data!.docs;

            return ListView.builder(
                itemCount: data.length,
                itemBuilder: (BuildContext context, index) {
                  return ListTile(
                    leading: "${index + 1}"
                        .text
                        .fontFamily(bold)
                        .color(darkFontGrey)
                        .xl
                        .make(),
                    title: '${orderField(data[index], 'order_code', fallback: '')}'
                        .text
                        .color(redColor)
                        .fontFamily(semibold)
                        .make(),
                    subtitle: '${orderField(data[index], 'total_amount', fallback: 0)}'
                        .numCurrency
                        .text
                        .fontFamily(semibold)
                        .make(),
                    trailing: IconButton(
                        onPressed: () {
                          Get.to(
                            () => OrdersDetails(
                              data: data[index],
                            ),
                          );
                        },
                        icon: const Icon(
                          Icons.arrow_forward_rounded,
                          color: darkFontGrey,
                        )),
                  );
                });
          }
        },
      ),
    );
  }
}
