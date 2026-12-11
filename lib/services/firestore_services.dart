import 'package:emart/consts/consts.dart';



class FireStoreServices {


  ///get users data
  /// The user document is read by its id. The rules only allow reading
  /// users/<uid>, so a query filtered on an 'id' field is refused and the
  /// profile screen used to sit on a spinner forever.
  static Stream<DocumentSnapshot<Map<String, dynamic>>> getUser(String uid) {
    return fireStore.collection(userCollection).doc(uid).snapshots();
  }

  ///get products according to category

    static Stream<QuerySnapshot<Map<String, dynamic>>> getProducts(String category) {
    return fireStore.collection(productsCollection).where('p_category',isEqualTo: category).snapshots();
    }

    static Stream<QuerySnapshot<Map<String, dynamic>>> getSubCategoryProducts(String title) {
      return fireStore.collection(productsCollection).where('p_subcategory',isEqualTo: title).snapshots();
    }

    /// get cart
    static Stream<QuerySnapshot<Map<String, dynamic>>> getCart(String uid) {
    return fireStore.collection(cartCollection).where('added_by', isEqualTo: uid).snapshots();
    }

    ///delete document

    static deleteDocument (docId){
    return fireStore.collection(cartCollection).doc(docId).delete();
    }

    /// get all chat messages
    static Stream<QuerySnapshot<Map<String, dynamic>>> getChatMessages(String docId) {
    return fireStore.collection(chatsCollection).doc(docId).collection(messagesCollection).orderBy('created_on', descending: false).snapshots();
    }
    
    
    static Stream<QuerySnapshot<Map<String, dynamic>>> getAllOrders() {
    return fireStore.collection(ordersCollection).where('order_by', isEqualTo: currentUser!.uid).snapshots();
    }


    static Stream<QuerySnapshot<Map<String, dynamic>>> getWishlists() {
    return fireStore.collection(productsCollection).where('p_wishlist', arrayContains: currentUser!.uid).snapshots();
    }


    static Stream<QuerySnapshot<Map<String, dynamic>>> getAllMessages() {
      return fireStore.collection(chatsCollection).where('fromId', isEqualTo: currentUser!.uid).snapshots();
    }

    static Future<List<int>> getCounts() async {
    var res = Future.wait([

      fireStore.collection(cartCollection).where('added_by', isEqualTo:  currentUser!.uid).get().then((value) {
        return value.docs.length;
      }),

      fireStore.collection(productsCollection).where('p_wishlist', arrayContains: currentUser!.uid).get().then((value) {
        return value.docs.length;
      }),

      fireStore.collection(ordersCollection).where('order_by', isEqualTo: currentUser!.uid).get().then((value) {
        return value.docs.length;
      }),

    ]);
    return res;
    }

    static Stream<QuerySnapshot<Map<String, dynamic>>> allProducts() {
    return fireStore.collection(productsCollection).snapshots();

    }

    static Future<QuerySnapshot<Map<String, dynamic>>> getFeaturedProducts() {
    return fireStore.collection(productsCollection).where("is_featured", isEqualTo: true ).get();
    }
    
    static Future<QuerySnapshot<Map<String, dynamic>>> searchProducts(String title) {
    return fireStore.collection(productsCollection).get();
    }






}