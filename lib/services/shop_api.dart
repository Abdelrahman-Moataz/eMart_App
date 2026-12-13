import 'package:emart/consts/consts.dart';
import 'package:emart/services/store.dart';

/// Where the shop screens get their data.
///
/// The running app points this at the store. Widget tests replace the two
/// functions with plain in-memory data, so the first-launch flow can be
/// pumped without a backend.
class ShopApi {
  /// Products marked `is_featured`, used by the promo carousel.
  static Future<List<Map<String, dynamic>>> Function() featured = Store.featured;

  /// Whether someone is signed in. Screens ask this instead of reading the
  /// backend directly, so a test or a recorder can stand in for a shopper.
  static bool Function() signedIn = () => signedInUser != null;

  /// Every order this shopper placed.
  static Stream<List<Map<String, dynamic>>> Function() orders = Store.orders;

  /// Every product in the catalogue.
  static Stream<List<Map<String, dynamic>>> Function() products = Store.allProducts;

  /// Rows as the plain maps the widgets draw.
  ///
  /// Kept so a test that hands in a list of maps reads the same way as a query
  /// result: every row gets its id in `_id`.
  static List<Map<String, dynamic>> toDocs(dynamic data) => Store.rows(data);
}
