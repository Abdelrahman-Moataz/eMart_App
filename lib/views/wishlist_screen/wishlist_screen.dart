import 'package:emart/l10n/tr.dart';
import 'package:emart/consts/consts.dart';
import 'package:emart/widgets_common/ordbek_widgets.dart';
import 'package:emart/services/firestore_services.dart';
import 'package:emart/widgets_common/loading_indecator.dart';
import 'package:emart/services/image_helper.dart';
import 'package:emart/widgets_common/sign_in_required.dart';
import 'package:emart/services/doc.dart';
import 'package:emart/services/money.dart';

class WishListScreen extends StatelessWidget {
  const WishListScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (auth.currentUser == null) {
      return const SignInRequired(what: 'Your wishlist');
    }
    return Scaffold(
      backgroundColor: whiteColor,
      appBar: AppBar(
        title:
            tr("My WishList").text.color(darkFontGrey).fontFamily(semibold).make(),
      ),
      body: StreamBuilder(
        stream: FireStoreServices.getWishlists(),
        builder: (BuildContext context, AsyncSnapshot<QuerySnapshot> snapshot) {
          if (snapshot.hasError) {
              return LoadFailed(error: snapshot.error);
            }
            if (!snapshot.hasData) {
            return Center(
              child: loadingIndicator(),
            );
          } else if (snapshot.data!.docs.isEmpty) {
            return tr("No favorites yet!").text.color(darkFontGrey).makeCentered();
          } else {
            var data = snapshot.data!.docs;
            return Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: data.length,
                    itemBuilder: (BuildContext context, int index) {
                      return ListTile(
                        leading: productImage(
                          data[index],
                          width: 80,
                          fit: BoxFit.cover,
                        ),
                        title: docText(data[index], 'p_name', fallback: tr('Product'))
                            .text
                            .fontFamily(semibold)
                            .size(16)
                            .make(),
                        subtitle: money(docField(data[index], 'p_price'))
                            .text
                            .color(redColor)
                            .fontFamily(semibold)
                            .make(),
                        trailing: const Icon(
                          Icons.favorite,
                          color: redColor,
                        ).onTap(() async {
                          fireStore
                              .collection(productsCollection)
                              .doc(data[index].id)
                              .set({
                            'p_wishlist': FieldValue.arrayRemove([currentUser!.uid])
                          }, SetOptions(merge: true));
                        }),
                      );
                    },
                  ),
                ),
              ],
            );
          }
        },
      ),
    );
  }
}
