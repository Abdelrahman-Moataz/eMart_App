import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

FirebaseAuth auth = FirebaseAuth.instance;
FirebaseFirestore fireStore = FirebaseFirestore.instance;
User? currentUser = auth.currentUser;

/// The signed-in user, or null when there is no Firebase app at all.
///
/// Screens that also run outside the app (layout previews, widget tests) read
/// the user through this instead of touching FirebaseAuth directly.
User? get signedInUser {
  try {
    return auth.currentUser;
  } catch (_) {
    return null;
  }
}

//collections
const userCollection = "users";
const productsCollection = "products";
const cartCollection = "cart";
const chatsCollection = 'chats';
const messagesCollection = 'messages';
const ordersCollection = "orders";
const reviewsCollection = "reviews";
