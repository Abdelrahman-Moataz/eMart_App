// A headless run of every buyer flow against the live project.
//
// It is not part of the app: it is how the port is checked without a phone.
// It signs a throwaway shopper up, then does what the screens do - read the
// catalogue, add to the cart, wishlist, place an order through place_order,
// rate a product, open a conversation, send a message - and finally checks that
// a write the policies refuse really is refused.
//
//   dart run tool/smoke.dart
//
// It writes real rows under a throwaway account. Nothing it does touches the
// demo shopper's or the demo shop's data.

import 'package:supabase/supabase.dart';

const String url = 'https://vlauhoffzecvrmzqslxc.supabase.co';
const String key = 'sb_publishable_olh_oTeuLwWoN_myn0I2cQ_SkenYm4X';

int passed = 0;
int failed = 0;

void check(String what, bool ok, [Object? detail]) {
  if (ok) {
    passed++;
    print('  ok   $what');
  } else {
    failed++;
    print('  FAIL $what${detail == null ? '' : ' -> $detail'}');
  }
}

Future<void> main() async {
// The 2.x client signs in with PKCE by default, which needs a code-verifier
// store; these headless tools have no browser round trip, so they use the
// implicit flow and each client keeps its own session in memory.
  final SupabaseClient db = SupabaseClient(url, key,
      authOptions: const AuthClientOptions(authFlowType: AuthFlowType.implicit));

  final String stamp = DateTime.now().millisecondsSinceEpoch.toString();
  final String email = 'ordbek.port.smoke$stamp@gmail.com';
  const String password = 'Smoke-Test-9x!';

  print('\n== sign up a throwaway shopper ==');
  final AuthResponse signUp =
      await db.auth.signUp(email: email, password: password);
  check('sign up returned a session', signUp.session != null);
  final String? me = db.auth.currentUser?.id;
  check('signed in as a new user', me != null, db.auth.currentUser);
  if (me == null) {
    print('cannot continue without a session');
    return;
  }

  print('\n== the profile row the app writes at sign up ==');
  await db.from('profiles').upsert(<String, dynamic>{
    'id': me,
    'name': 'Smoke Shopper',
    'email': email,
    'image_url': '',
    'cart_count': '00',
    'wishlist_count': '00',
    'order_count': '00',
  }).select();
  final List<dynamic> profile =
      await db.from('profiles').select().eq('id', me);
  check('own profile reads back', profile.length == 1);
  check('name is the one written', '${profile.first['name']}' == 'Smoke Shopper');

  print('\n== the catalogue, before signing in and after ==');
  final List<dynamic> products =
      await db.from('products').select().order('created_at', ascending: false);
  // At least the 35 the demo shop was seeded with: the project also collects
  // products the shop itself publishes, so the count only ever grows.
  check('catalogue has the 35 seeded products', products.length >= 35,
      products.length);
  // The newest product is not necessarily one with a photo (a shop can publish
  // one before adding pictures), so the flow uses the newest that has one.
  Map<String, dynamic>? withPhoto;
  for (final dynamic p in products) {
    if (p['p_imgs'] is List && (p['p_imgs'] as List).isNotEmpty) {
      withPhoto = Map<String, dynamic>.from(p as Map);
      break;
    }
  }
  final Map<String, dynamic> first =
      withPhoto ?? Map<String, dynamic>.from(products.first);
  check('a product carries a photo',
      first['p_imgs'] is List && (first['p_imgs'] as List).isNotEmpty);
  check('a product carries its vendor', first['vendor_id'] != null);
  final String productId = '${first['id']}';
  final String vendorId = '${first['vendor_id']}';

  print('\n== cart: add, read, price ==');
  await db.from('cart').insert(<String, dynamic>{
    'added_by': me,
    'vendor_id': vendorId,
    'title': '${first['p_name']}',
    'img': '${(first['p_imgs'] as List).first}'.substring(0, 40),
    'seller_name': '${first['p_seller']}',
    'color': (first['p_colors'] as List).isEmpty
        ? null
        : (first['p_colors'] as List).first,
    'qty': 2,
    't_price': '${first['p_price']}',
    'is_featured': false,
  }).select();
  final List<dynamic> cart = await db.from('cart').select().eq('added_by', me);
  check('cart holds the row just added', cart.length == 1, cart.length);
  check('cart row carries the quantity', '${cart.first['qty']}' == '2');

  print('\n== wishlist: a shopper may change p_wishlist and nothing else ==');
  await db.from('products').update(<String, dynamic>{
    'p_wishlist': <String>[me],
  }).eq('id', productId).select();
  final List<dynamic> wish =
      await db.from('products').select().contains('p_wishlist', <String>[me]);
  check('the product is in my wishlist', wish.length == 1, wish.length);
  try {
    await db
        .from('products')
        .update(<String, dynamic>{'p_name': 'renamed by a shopper'}).eq('id', productId).select();
    check('renaming a product is refused', false, 'the write was allowed');
  } on PostgrestException catch (e) {
    check('renaming a product is refused', true, e.code);
  }

  print('\n== placing an order through place_order ==');
  final String orderId = await db.rpc('place_order', params: <String, dynamic>{
    'p_order': <String, dynamic>{
      'order_code': 'SMOKE-$stamp',
      'order_date': DateTime.now().toUtc().toIso8601String(),
      'order_by_name': 'Smoke Shopper',
      'order_by_email': email,
      'order_by_address': '1 Test Street',
      'order_by_state': 'Cairo',
      'order_by_city': 'Cairo',
      'order_by_phone': '01000000000',
      'order_by_postalcode': '11511',
      'shipping_method': 'Home Delivery',
      'payment_method': 'Cash on Delivery',
      'total_amount': '${first['p_price']}',
    },
    'p_items': <Map<String, dynamic>>[
      <String, dynamic>{
        'vendor_id': vendorId,
        'title': '${first['p_name']}',
        'img': '',
        'color': null,
        'qty': 2,
        'tPrice': '${first['p_price']}',
      },
    ],
  }).then<String>((dynamic v) => '$v');
  check('place_order returned an order id', orderId.isNotEmpty, orderId);
  final List<dynamic> orders = await db
      .from('orders_with_items')
      .select()
      .eq('order_by', me)
      .order('order_date', ascending: false);
  check('the order reads back through the view', orders.length == 1,
      orders.length);
  final Map<String, dynamic> order = Map<String, dynamic>.from(orders.first);
  check('the view rebuilds orders[] with one line', (order['orders'] as List).length == 1,
      order['orders']);
  check('the view rebuilds vendors[]', (order['vendors'] as List).contains(vendorId),
      order['vendors']);
  final List<dynamic> items =
      await db.from('order_items').select().eq('order_id', orderId);
  check('the line item was written with the order', items.length == 1);

  print('\n== a review ==');
  await db.from('reviews').upsert(<String, dynamic>{
    'id': '${productId}_$me',
    'product_id': productId,
    'order_by': me,
    'name': 'Smoke Shopper',
    'rating': 4,
    'comment': 'Smoke test review',
  }).select();
  final List<dynamic> reviews =
      await db.from('reviews').select().eq('product_id', productId);
  // Every run of this tool leaves a review on the same product, so the count
  // only ever grows; what matters is that this run's row is among them.
  final bool mine = reviews.any((dynamic r) => r['order_by'] == me);
  check('the review reads back', mine, reviews.length);

  print('\n== a conversation with the shop ==');
  final String chatId = await db.rpc('open_chat', params: <String, dynamic>{
    'p_friend': vendorId,
    'p_friend_name': 'Shop Demo Store',
    'p_sender_name': 'Smoke Shopper',
  }).then<String>((dynamic v) => '$v');
  check('open_chat returned an id', chatId.isNotEmpty, chatId);
  final String again = await db.rpc('open_chat', params: <String, dynamic>{
    'p_friend': vendorId,
    'p_friend_name': 'Shop Demo Store',
    'p_sender_name': 'Smoke Shopper',
  }).then<String>((dynamic v) => '$v');
  check('opening it twice gives the same conversation', chatId == again,
      '$chatId / $again');

  await db.from('messages').insert(<String, dynamic>{
    'chat_id': chatId,
    'uid': me,
    'msg': 'Hello from the smoke test',
  }).select();
  final List<dynamic> messages =
      await db.from('messages').select().eq('chat_id', chatId);
  check('the message reads back', messages.length == 1);
  final List<dynamic> chatRow =
      await db.from('chats').select().eq('id', chatId);
  check('the conversation preview follows the message',
      '${chatRow.first['last_msg']}' == 'Hello from the smoke test',
      chatRow.first['last_msg']);
  final List<dynamic> members =
      await db.from('chat_members').select().eq('chat_id', chatId);
  check('both people are members', members.length == 2, members.length);

  print('\n== what the policies must refuse ==');
  try {
    await db.from('profiles').select().neq('id', me);
    final List<dynamic> others = await db.from('profiles').select().neq('id', me);
    check('another shopper\'s profile is not readable', others.isEmpty,
        others.length);
  } on PostgrestException catch (e) {
    check('another shopper\'s profile is not readable', true, e.code);
  }
  try {
    await db
        .from('orders')
        .update(<String, dynamic>{'total_amount': '0'}).eq('id', orderId).select();
    final List<dynamic> touched = await db
        .from('orders')
        .update(<String, dynamic>{'order_confirmed': true}).eq('id', orderId).select();
    check('a shopper cannot move their own order', touched.isEmpty, touched.length);
  } on PostgrestException catch (e) {
    check('a shopper cannot move their own order', true, e.code);
  }
  final List<dynamic> foreignMessages = await db
      .from('messages')
      .select()
      .eq('chat_id', 'a-chat-that-is-not-mine');
  check('a conversation that is not mine reads as nothing',
      foreignMessages.isEmpty);

  print('\n== cart cleanup ==');
  await db.from('cart').delete().eq('added_by', me).select();
  final List<dynamic> left = await db.from('cart').select().eq('added_by', me);
  check('the cart row is gone', left.isEmpty);

  print('\n$passed passed, $failed failed');
  print('throwaway account: $email (id $me)');
  await db.auth.signOut();
}
