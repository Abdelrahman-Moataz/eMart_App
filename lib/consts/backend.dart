import 'package:supabase_flutter/supabase_flutter.dart';

/// The backend both apps talk to.
///
/// The publishable key is the only key this project accepts: the legacy anon
/// key is switched off, and every endpoint answers it with "Invalid API key".
/// A publishable key is meant to ship inside the app; it grants nothing on its
/// own, because row level security decides what a signed-in person may read or
/// write.
const String supabaseUrl = 'https://vlauhoffzecvrmzqslxc.supabase.co';
const String supabaseKey = 'sb_publishable_olh_oTeuLwWoN_myn0I2cQ_SkenYm4X';

/// The client. Throws only if it is read before `Supabase.initialize` ran,
/// which is why every access goes through [currentUser] and friends.
SupabaseClient get supabase => Supabase.instance.client;

/// The signed-in person, in the shape the screens already use.
///
/// It carries the same two fields the Firebase user did - `uid` and `email` -
/// so a screen that reads `currentUser!.uid` did not have to change.
class AppUser {
  final String uid;
  final String email;

  const AppUser(this.uid, this.email);
}

/// The signed-in person, or null when nobody is.
///
/// Screens that also run outside the app (layout previews, widget tests) read
/// the user through this instead of touching the client directly, so a missing
/// backend reads as "signed out" rather than throwing.
AppUser? get currentUser {
  try {
    final User? user = supabase.auth.currentUser;
    if (user == null) return null;
    return AppUser(user.id, user.email ?? '');
  } catch (_) {
    return null;
  }
}

/// The same thing, under the name the screens already call it by.
AppUser? get signedInUser => currentUser;

/// The signed-in person's id, or null.
String? get currentUserId => currentUser?.uid;

// Tables. The names are the same ones the app has always used for its
// collections, so the code reads the way it did.
const userCollection = 'profiles';
const vendorsCollection = 'vendors';
const productsCollection = 'products';
const cartCollection = 'cart';
const chatsCollection = 'chats';
const messagesCollection = 'messages';
const ordersCollection = 'orders';
const orderItemsCollection = 'order_items';
const reviewsCollection = 'reviews';
