

import 'package:emart/consts/consts.dart';
import 'package:emart/services/auth_errors.dart';
import 'package:emart/l10n/tr.dart';
import 'package:emart/models/categories_model.dart';
import 'package:emart/views/auth_screen/login_screen.dart';
import 'package:flutter/services.dart';

class ProductController extends GetxController{

  // A product screen opens with one in the basket, so the total shows the
  // price straight away and Add to cart works on the first tap. Starting at 0
  // meant a fresh product could not be added at all.
  var quantity = 1.obs;
  var colorIndex = 0.obs;

  var subCat = [];

  var isFav = false.obs;


  getSubCategories(title)async {
    subCat.clear();
     var data = await rootBundle.loadString("lib/services/category_model.json");
     var decoded = categoryModelFromJson(data);
     var s = decoded.categories.where((element) => element.name == title).toList();

     for(var e in s[0].subcategory){
       subCat.add(e);
     }
  }


  changeColorIndex(index){
    colorIndex.value = index;
  }


  increaseQuantity(totalQuantity){
    if(quantity.value < totalQuantity){
      quantity.value++;
    }
  }

  decreaseQuantity(){
    if(quantity.value > 0){
      quantity.value--;
    }
  }


  addToCart({title, img, sellerName, color, qty, tPrice, context, vendorId})async{
    if (auth.currentUser == null) {
      VxToast.show(context, msg: tr("Sign in to add items to the cart"));
      Get.to(() => const LoginScreen());
      return;
    }
    await fireStore.collection(cartCollection).doc().set({

      'title': title,
      'img':img,
      'sellerName': sellerName,
      'color': color,
      'qty': qty,
      'tPrice': tPrice,
      'vendor_id': vendorId,
      'added_by': currentUser!.uid,
      'is_featured': false,
    }).catchError((error){
      VxToast.show(context, msg: friendlyError(error));
    });
  }

  resetValues(){
    quantity.value = 1;
    colorIndex.value = 0;
  }
  
  addToWishList(docId,context)async {
    await fireStore.collection(productsCollection).doc(docId).set({

      'p_wishlist': FieldValue.arrayUnion([
        currentUser!.uid
      ])


    }, SetOptions(merge: true));
    isFav(true);
    VxToast.show(context, msg: "Added to wishList");
  }

  removeFromWishList(docId, context)async {
    await fireStore.collection(productsCollection).doc(docId).set({

      'p_wishlist': FieldValue.arrayRemove([
        currentUser!.uid
      ])


    }, SetOptions(merge: true));
    isFav(false);
    VxToast.show(context, msg: "Removed from wishList");
  }


  checkIfFav(data) async {
    // Firestore field names are case sensitive and older products were saved
    // with 'p_wishList', so accept either spelling and never assume the field
    // exists.
    final dynamic raw = data['p_wishlist'] ?? data['p_wishList'];
    final List wishList = raw is List ? raw : const [];
    isFav(wishList.contains(currentUser!.uid));
  }



}