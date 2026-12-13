import 'package:emart/consts/consts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:emart/services/firestore_services.dart';

/// Where the shop screens get their data.
///
/// The running app points this at Firestore. Widget tests replace the two
/// functions with plain in-memory data, so the first-launch flow can be
/// pumped without a Firebase app.
class ShopApi {
  /// Products marked `is_featured`, used by the promo carousel.
  static Future<List<Map<String, dynamic>>> Function() featured =
      _featuredFromFirestore;

  /// Whether someone is signed in. Screens ask this instead of reading
  /// Firebase directly, so a test or a recorder can stand in for a shopper.
  static bool Function() signedIn = () => signedInUser != null;

  /// Every order this shopper placed.
  static Stream<List<Map<String, dynamic>>> Function() orders =
      _ordersFromFirestore;

  /// Every product in the catalogue.
  static Stream<List<Map<String, dynamic>>> Function() products =
      _productsFromFirestore;

  /// Turns a Firestore snapshot into the plain maps the widgets draw.
  static List<Map<String, dynamic>> toDocs(dynamic snapshot) {
    final List<Map<String, dynamic>> out = [];
    if (snapshot is QuerySnapshot) {
      for (final doc in snapshot.docs) {
        final data = Map<String, dynamic>.from(doc.data() as Map);
        data['_id'] = doc.id;
        out.add(data);
      }
    }
    return out;
  }

  static Future<List<Map<String, dynamic>>> _featuredFromFirestore() async =>
      toDocs(await FireStoreServices.getFeaturedProducts());

  static Stream<List<Map<String, dynamic>>> _ordersFromFirestore() =>
      FireStoreServices.getAllOrders().map<List<Map<String, dynamic>>>(toDocs);

  static Stream<List<Map<String, dynamic>>> _productsFromFirestore() =>
      FireStoreServices.allProducts().map<List<Map<String, dynamic>>>(toDocs);
}
