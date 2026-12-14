import 'package:emart/consts/consts.dart';
import 'package:emart/services/auth_errors.dart';
import 'package:emart/services/data_errors.dart';
import 'package:emart/l10n/tr.dart';
import 'package:emart/models/categories_model.dart';
import 'package:emart/services/store.dart';
import 'package:emart/views/auth_screen/login_screen.dart';
import 'package:flutter/services.dart';

class ProductController extends GetxController {
  // A product screen opens with one in the basket, so the total shows the
  // price straight away and Add to cart works on the first tap. Starting at 0
  // meant a fresh product could not be added at all.
  var quantity = 1.obs;
  var colorIndex = 0.obs;

  var subCat = [];

  var isFav = false.obs;

  /// Which product this controller is holding state for. The screen resets the
  /// count when it opens a different one, so a quantity never follows the
  /// shopper from product to product.
  String productId = '';

  getSubCategories(title) async {
    subCat.clear();
    var data = await rootBundle.loadString("lib/services/category_model.json");
    var decoded = categoryModelFromJson(data);
    var s = decoded.categories.where((element) => element.name == title).toList();

    for (var e in s[0].subcategory) {
      subCat.add(e);
    }
  }

  changeColorIndex(index) {
    colorIndex.value = index;
  }

  increaseQuantity(totalQuantity) {
    if (quantity.value < totalQuantity) {
      quantity.value++;
    }
  }

  decreaseQuantity() {
    if (quantity.value > 0) {
      quantity.value--;
    }
  }

  /// Who is signed in, or null when the app cannot tell yet.
  ///
  /// Reading the signed-in user used to throw when auth was not ready, which
  /// turned a tap into a crash. Not knowing is treated as not signed in.
  bool get _authReady {
    try {
      currentUser;
      return true;
    } catch (_) {
      return false;
    }
  }

  AppUser? get _user {
    try {
      return currentUser;
    } catch (_) {
      return null;
    }
  }

  addToCart(
      {title,
      img,
      sellerName,
      color,
      qty,
      tPrice,
      context,
      vendorId,
      productId}) async {
    final bool authReady = _authReady;
    final AppUser? user = authReady ? _user : null;
    if (user == null) {
      // Signed out: say so and offer the way in. If the app cannot reach auth
      // at all it stays quiet rather than nagging about a state it cannot see.
      if (authReady) {
        VxToast.show(context, msg: tr("Sign in to add items to the cart"));
        Get.to(() => const LoginScreen());
      }
      return;
    }
    try {
      await Store.addToCart(<String, dynamic>{
        // Which product this line is, so the order can take the stock off it.
        'product_id': (productId == null || '$productId'.isEmpty) ? null : '$productId',
        'title': '$title',
        'img': '$img',
        'seller_name': '$sellerName',
        'color': color,
        'qty': qty ?? 1,
        't_price': '$tPrice',
        'vendor_id': (vendorId == null || '$vendorId'.isEmpty) ? null : '$vendorId',
        'is_featured': false,
      });
    } catch (error) {
      VxToast.show(context, msg: friendlyDataError(error));
    }
  }

  resetValues() {
    quantity.value = 1;
    colorIndex.value = 0;
  }

  /// The heart fills the moment it is tapped; the write follows and never
  /// takes the fill back off the screen.
  addToWishList(docId, context) async {
    isFav(true);
    // The heart's own animation is the feedback; a toast on top of it is noise.

    try {
      final AppUser? user = _user;
      if (user == null) return;
      await Store.setWishlisted('$docId', true);
    } catch (error) {
      logWishError(error);
    }
  }

  removeFromWishList(docId, context) async {
    isFav(false);

    try {
      final AppUser? user = _user;
      if (user == null) return;
      await Store.setWishlisted('$docId', false);
    } catch (error) {
      logWishError(error);
    }
  }

  /// Kept in the log, not on the screen: the shopper already saw the heart
  /// fill, and a raw database error would read as a broken shop.
  void logWishError(Object error) {
    // ignore: avoid_print
    print('wishlist write failed: $error');
  }

  checkIfFav(data) async {
    // Field names are case sensitive and older products were saved with
    // 'p_wishList', so accept either spelling and never assume the field
    // exists.
    final dynamic raw = data['p_wishlist'] ?? data['p_wishList'];
    final List wishList = raw is List ? raw : const [];
    final AppUser? user = _user;
    isFav(user != null && wishList.contains(user.uid));
  }
}
