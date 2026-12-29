import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:emart/services/write_guard.dart';

/// Where the shop screens get their data.
///
/// Every read returns plain maps, the same shape the widgets already draw, so
/// a screen does not know or care which database is behind it. Row ids arrive
/// as `id`, and `_id` is set to the same value because the catalogue rows have
/// always been read as `p['_id']`.
///
/// Every write goes through `guardedWrite`, so a write the policies refuse is
/// thrown as a refusal instead of quietly changing nothing.
class Store {
  static SupabaseClient get db => Supabase.instance.client;

  /// The signed-in user's id, or null when nobody is signed in.
  static String? get uid {
    try {
      return db.auth.currentUser?.id;
    } catch (_) {
      return null;
    }
  }

  static bool get signedIn => uid != null;

  static String get myEmail {
    try {
      return db.auth.currentUser?.email ?? '';
    } catch (_) {
      return '';
    }
  }

  // ------------------------------------------------------------------ rows --
  /// One row as a plain map, with `_id` filled in.
  static Map<String, dynamic>? row(dynamic raw) {
    final Map<String, dynamic>? map = asRow(raw);
    if (map == null) return null;
    map['_id'] = '${map['id'] ?? map['_id'] ?? ''}';
    return map;
  }

  /// Many rows as plain maps, each with `_id` filled in.
  static List<Map<String, dynamic>> rows(dynamic data) {
    final List<Map<String, dynamic>> out = <Map<String, dynamic>>[];
    for (final Map<String, dynamic> raw in asRows(data)) {
      final Map<String, dynamic>? map = row(raw);
      if (map != null) out.add(map);
    }
    return out;
  }

  // ------------------------------------------------------- live reads ------
  static int _channelSeq = 0;

  /// A read that stays current.
  ///
  /// It runs [fetch] once and then again whenever one of the [watch] tables
  /// changes. The tables are only a signal: the query itself is re-run, so row
  /// level security decides what comes back, and a view (`orders_with_items`)
  /// can be read live even though views are never broadcast themselves.
  static Stream<List<Map<String, dynamic>>> live({
    required Future<dynamic> Function(SupabaseClient db) fetch,
    required List<String> watch,
  }) {
    late StreamController<List<Map<String, dynamic>>> controller;
    RealtimeChannel? channel;
    StreamSubscription<AuthState>? authSub;
    bool closed = false;

    Future<void> refresh() async {
      try {
        final dynamic data = await fetch(db);
        if (!closed) controller.add(rows(data));
      } catch (error) {
        if (!closed) controller.addError(error);
      }
    }

    // A channel that joins while nobody is signed in stays anonymous for the
    // rest of its life: the client sets its token when the session arrives, but
    // an already-joined channel is never re-authorised, so it receives nothing.
    // Measured on the live project: subscribing before signing in gave zero
    // events, subscribing after gave every one. So the channel is rebuilt when
    // the person signs in or out. A token refresh does not need this - the
    // client re-authorises the existing channel for that.
    void openChannel() {
      final RealtimeChannel ch = db.channel('store-live-${_channelSeq++}');
      for (final String table in watch) {
        ch.onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: table,
          callback: (PostgresChangePayload payload) => refresh(),
        );
      }
      ch.subscribe();
      channel = ch;
    }

    /// A channel that joins before the session exists stays anonymous for the
    /// rest of its life, so a screen built while a saved session was still
    /// being restored never heard a change. A channel is opened only once there
    /// is a session; the auth listener below opens it when the session arrives.
    void openWhenSignedIn() {
      if (db.auth.currentSession == null) {
        debugPrint('live: waiting for the session before subscribing');
        return;
      }
      openChannel();
    }

    void reopen() {
      final RealtimeChannel? old = channel;
      channel = null;
      if (old != null) db.removeChannel(old);
      try {
        openWhenSignedIn();
      } catch (error) {
        debugPrint('live: no realtime channel ($error)');
      }
      refresh();
    }

    controller = StreamController<List<Map<String, dynamic>>>(
      onListen: () async {
        await refresh();
        if (closed) return;
        // A live channel is an extra, not the read itself: where there is no
        // backend (a widget test) the screen shows the read's own error instead
        // of crashing on the way to a channel it cannot open.
        try {
          openWhenSignedIn();
        } catch (error) {
          debugPrint('live: no realtime channel ($error)');
        }
        try {
          authSub = db.auth.onAuthStateChange.listen((AuthState state) {
            if (closed) return;
            if (state.event == AuthChangeEvent.signedIn ||
                state.event == AuthChangeEvent.signedOut) {
              reopen();
            }
          });
        } catch (error) {
          debugPrint('live: no auth listener ($error)');
        }
      },
      onCancel: () {
        closed = true;
        authSub?.cancel();
        authSub = null;
        final RealtimeChannel? ch = channel;
        channel = null;
        if (ch != null) db.removeChannel(ch);
      },
    );

    return controller.stream;
  }

  /// A read with no live updates, for a screen that only looks once.
  static Future<List<Map<String, dynamic>>> once(
    Future<dynamic> Function(SupabaseClient db) fetch,
  ) async {
    return rows(await fetch(db));
  }

  // --------------------------------------------------------------- reads ---
  static Stream<List<Map<String, dynamic>>> allProducts() => live(
        watch: const <String>['products'],
        fetch: (db) => db.from('products').select().order('created_at', ascending: false),
      );

  static Stream<List<Map<String, dynamic>>> productsInCategory(String category) =>
      live(
        watch: const <String>['products'],
        fetch: (db) => db
            .from('products')
            .select()
            .eq('p_category', category)
            .order('created_at', ascending: false),
      );

  static Stream<List<Map<String, dynamic>>> productsInSubcategory(String title) =>
      live(
        watch: const <String>['products'],
        fetch: (db) => db
            .from('products')
            .select()
            .eq('p_subcategory', title)
            .order('created_at', ascending: false),
      );

  static Stream<List<Map<String, dynamic>>> cart() {
    final String? me = uid;
    if (me == null) return Stream<List<Map<String, dynamic>>>.value(const []);
    return live(
      watch: const <String>['cart'],
      fetch: (db) => db.from('cart').select().eq('added_by', me).order('created_at', ascending: true),
    );
  }

  static Stream<List<Map<String, dynamic>>> wishlist() {
    final String? me = uid;
    if (me == null) return Stream<List<Map<String, dynamic>>>.value(const []);
    return live(
      watch: const <String>['products'],
      fetch: (db) => db.from('products').select().contains('p_wishlist', <String>[me]),
    );
  }

  /// The shopper's orders with their line items, through the view that rebuilds
  /// the arrays the screens already read.
  static Stream<List<Map<String, dynamic>>> orders() {
    final String? me = uid;
    if (me == null) return Stream<List<Map<String, dynamic>>>.value(const []);
    return live(
      watch: const <String>['orders', 'order_items'],
      fetch: (db) => db
          .from('orders_with_items')
          .select()
          .eq('order_by', me)
          .order('order_date', ascending: false),
    );
  }

  static Stream<List<Map<String, dynamic>>> conversations() {
    final String? me = uid;
    if (me == null) return Stream<List<Map<String, dynamic>>>.value(const []);
    return live(
      watch: const <String>['chats'],
      fetch: (db) => db
          .from('chats')
          .select()
          .or('from_id.eq.$me,to_id.eq.$me')
          .order('created_on', ascending: false),
    );
  }

  static Stream<List<Map<String, dynamic>>> messages(String chatId) => live(
        watch: const <String>['messages'],
        fetch: (db) => db
            .from('messages')
            .select()
            .eq('chat_id', chatId)
            // postgrest's order() is descending unless told otherwise, and a
            // conversation reads oldest first. Without this the chat list came
            // out upside down.
            .order('created_on', ascending: true),
      );

  static Stream<List<Map<String, dynamic>>> reviewsOf(String productId) => live(
        watch: const <String>['reviews'],
        fetch: (db) => db
            .from('reviews')
            .select()
            .eq('product_id', productId)
            .order('created_on', ascending: false),
      );

  /// The signed-in shopper's own row, watched so a name change lands at once.
  static Stream<List<Map<String, dynamic>>> myProfile() {
    final String? me = uid;
    if (me == null) return Stream<List<Map<String, dynamic>>>.value(const []);
    return live(
      watch: const <String>['profiles'],
      fetch: (db) => db.from('profiles').select().eq('id', me).limit(1),
    );
  }

  static Future<List<Map<String, dynamic>>> featured() => once(
        (db) => db.from('products').select().eq('is_featured', true),
      );

  static Future<List<Map<String, dynamic>>> searchProducts(String text) => once(
        (db) => db
            .from('products')
            .select()
            .ilike('p_name', '%${text.trim()}%')
            .order('created_at', ascending: false),
      );

  /// Cart, wishlist and order counts for the profile badges.
  static Future<List<int>> counts() async {
    final String? me = uid;
    if (me == null) return <int>[0, 0, 0];
    final List<dynamic> results = await Future.wait(<Future<dynamic>>[
      db.from('cart').select('id').eq('added_by', me),
      db.from('products').select('id').contains('p_wishlist', <String>[me]),
      db.from('orders').select('id').eq('order_by', me),
    ]);
    return results.map<int>((dynamic r) => asRows(r).length).toList();
  }

  // -------------------------------------------------------------- writes ---
  static Future<void> addToCart(Map<String, dynamic> item) async {
    final String? me = uid;
    if (me == null) throw WriteRefused('add to cart while signed out');
    await guardedWrite(
      () => db
          .from('cart')
          .insert(<String, dynamic>{...item, 'added_by': me})
          .select(),
      what: 'add to cart',
    );
  }

  /// The phone's address for notifications, written against the account that
  /// is signed in. One row per device: signing in again on the same phone
  /// replaces the row rather than adding another.
  static Future<void> saveDeviceToken({
    required String uid,
    required String token,
    String platform = 'android',
  }) async {
    await guardedWrite(
      () => db.from('device_tokens').upsert(<String, dynamic>{
        'token': token,
        'user_id': uid,
        'platform': platform,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).select(),
      what: 'save the notification address',
    );
  }

  /// Signing out takes this phone off the account's notifications.
  static Future<void> removeDeviceToken(String token) async {
    await guardedWrite(
      () => db.from('device_tokens').delete().eq('token', token).select(),
      what: 'remove the notification address',
    );
  }

  /// Every governorate the shop delivers to, with its price.
  static Future<List<Map<String, dynamic>>> deliveryZones() async {
    final dynamic data = await db
        .from('delivery_zones')
        .select()
        .eq('active', true)
        .order('fee')
        .order('name_en');
    return rows(data);
  }

  /// What the shop charges to deliver to one governorate, asked of the
  /// database so the app can never quote a price the order will not honour.
  static Future<Map<String, dynamic>?> deliveryQuote(String governorate) async {
    final dynamic data =
        await db.rpc('delivery_quote', params: <String, dynamic>{'p_governorate': governorate});
    if (data is Map) return Map<String, dynamic>.from(data);
    return null;
  }

  static Future<void> removeFromCart(String id) async {
    await guardedWrite(
      () => db.from('cart').delete().eq('id', id).select(),
      what: 'remove from cart',
    );
  }

  static Future<void> clearCart(List<String> ids) async {
    if (ids.isEmpty) return;
    await guardedWrite(
      () => db.from('cart').delete().inFilter('id', ids).select(),
      what: 'empty the cart',
    );
  }

  /// Adds or removes the shopper from a product's wishlist.
  ///
  /// The array is rewritten whole because the policy allows a shopper to change
  /// `p_wishlist` and nothing else, and a trigger refuses anything else on the
  /// row.
  static Future<void> setWishlisted(String productId, bool wanted) async {
    final String? me = uid;
    if (me == null) throw WriteRefused('wishlist while signed out');
    final dynamic current = await db
        .from('products')
        .select('p_wishlist')
        .eq('id', productId)
        .maybeSingle();
    final List<String> list = <String>[];
    final dynamic raw = (asRow(current) ?? <String, dynamic>{})['p_wishlist'];
    if (raw is List) {
      for (final dynamic item in raw) {
        final String value = '$item';
        if (value.isNotEmpty && value != me) list.add(value);
      }
    }
    if (wanted) list.add(me);
    await guardedWrite(
      () => db.from('products').update(<String, dynamic>{
        'p_wishlist': list,
      }).eq('id', productId).select(),
      what: wanted ? 'add to wishlist' : 'remove from wishlist',
    );
  }

  /// Places an order and its line items in one statement.
  ///
  /// Returns the new order id. Nothing is written if any line item is refused.
  static Future<String> placeOrder({
    required Map<String, dynamic> order,
    required List<Map<String, dynamic>> items,
  }) async {
    return guardedRpc<String>(
      () async {
        final dynamic id = await db.rpc('place_order', params: <String, dynamic>{
          'p_order': order,
          'p_items': items,
        });
        return id == null ? null : '$id';
      },
      what: 'place order',
    );
  }

  /// Opens (or finds) the conversation with a shop. Returns its id.
  static Future<String> openChat({
    required String friendId,
    required String friendName,
    required String senderName,
  }) async {
    return guardedRpc<String>(
      () async {
        final dynamic id = await db.rpc('open_chat', params: <String, dynamic>{
          'p_friend': friendId,
          'p_friend_name': friendName,
          'p_sender_name': senderName,
        });
        return id == null ? null : '$id';
      },
      what: 'open the conversation',
    );
  }

  static Future<void> sendMessage(String chatId, String message) async {
    final String? me = uid;
    if (me == null) throw WriteRefused('send a message while signed out');
    await guardedWrite(
      () => db.from('messages').insert(<String, dynamic>{
        'chat_id': chatId,
        'uid': me,
        'msg': message,
      }).select(),
      what: 'send the message',
    );
  }

  /// One review per shopper per product: the id is `productId_uid`, so rating
  /// again replaces the shopper's own review instead of adding another.
  static Future<void> saveReview({
    required String productId,
    required String name,
    required int rating,
    required String comment,
  }) async {
    final String? me = uid;
    if (me == null) throw WriteRefused('review while signed out');
    await guardedWrite(
      () => db.from('reviews').upsert(<String, dynamic>{
        'id': '${productId}_$me',
        'product_id': productId,
        'order_by': me,
        'name': name,
        'rating': rating,
        'comment': comment,
      }).select(),
      what: 'save the review',
    );
  }

  /// The signed-in shopper's own profile row.
  static Future<void> saveProfile(Map<String, dynamic> fields) async {
    final String? me = uid;
    if (me == null) throw WriteRefused('save the profile while signed out');
    await guardedWrite(
      () => db.from('profiles').upsert(<String, dynamic>{
        ...fields,
        'id': me,
      }).select(),
      what: 'save the profile',
    );
  }

  static Future<void> changePassword(String password) async {
    try {
      await db.auth.updateUser(UserAttributes(password: password));
    } on AuthException catch (error) {
      debugPrint('password change failed: ${error.message}');
      rethrow;
    }
  }
}
