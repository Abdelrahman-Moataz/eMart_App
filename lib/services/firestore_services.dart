import 'package:emart/services/store.dart';

/// The queries the screens ask for, by the names they have always used.
///
/// It used to talk to Firestore directly. Now every one of these is the store
/// doing the same query, returning plain rows, so a screen keeps calling the
/// same method and gets the same shape back.
class FireStoreServices {
  /// The signed-in person's own row, watched so a name or photo change lands
  /// at once.
  static Stream<List<Map<String, dynamic>>> getUser(String uid) {
    return Store.live(
      watch: const <String>['profiles'],
      fetch: (db) => db.from('profiles').select().eq('id', uid).limit(1),
    );
  }

  static Stream<List<Map<String, dynamic>>> getProducts(String category) =>
      Store.productsInCategory(category);

  static Stream<List<Map<String, dynamic>>> getSubCategoryProducts(String title) =>
      Store.productsInSubcategory(title);

  static Stream<List<Map<String, dynamic>>> getCart(String uid) => Store.cart();

  /// Deletes one cart row. The policy allows only the shopper's own, and a
  /// refusal is thrown rather than silently ignored.
  static Future<void> deleteDocument(String docId) => Store.removeFromCart(docId);

  static Stream<List<Map<String, dynamic>>> getChatMessages(String docId) =>
      Store.messages(docId);

  static Stream<List<Map<String, dynamic>>> getAllOrders() => Store.orders();

  static Stream<List<Map<String, dynamic>>> getWishlists() => Store.wishlist();

  static Stream<List<Map<String, dynamic>>> getAllMessages() =>
      Store.conversations();

  /// Cart, wishlist and order counts, in that order.
  static Future<List<int>> getCounts() => Store.counts();

  static Stream<List<Map<String, dynamic>>> allProducts() => Store.allProducts();

  static Future<List<Map<String, dynamic>>> getFeaturedProducts() =>
      Store.featured();

  static Future<List<Map<String, dynamic>>> searchProducts(String title) =>
      Store.searchProducts(title);
}
