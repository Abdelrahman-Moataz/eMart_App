// What each app actually receives when the other one writes.
//
// Run twice, once per role, against the live project: the vendor changes a
// product's price and colour while the shopper watches, and the shopper places
// an order while the vendor watches. Every realtime payload is printed as one
// JSON line so the two logs can be compared.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:supabase/supabase.dart';

const String url = 'https://vlauhoffzecvrmzqslxc.supabase.co';
const String key = 'sb_publishable_olh_oTeuLwWoN_myn0I2cQ_SkenYm4X';

void log(Map<String, dynamic> row) =>
    print(jsonEncode(<String, dynamic>{'at': DateTime.now().toIso8601String(), ...row}));

Future<void> main(List<String> args) async {
  final String role = args.firstWhere((String a) => a.startsWith('--role='),
      orElse: () => '--role=none').split('=').last;
  final String email = args.firstWhere((String a) => a.startsWith('--email=')).split('=').last;
  final String password = args.firstWhere((String a) => a.startsWith('--password=')).split('=').last;
  final String productId = args.firstWhere((String a) => a.startsWith('--product=')).split('=').last;
  final String vendorId = args.firstWhere((String a) => a.startsWith('--vendor=')).split('=').last;

// The 2.x client signs in with PKCE by default, which needs a code-verifier
// store; these headless tools have no browser round trip, so they use the
// implicit flow and each client keeps its own session in memory.
  final SupabaseClient client = SupabaseClient(url, key,
      authOptions: const AuthClientOptions(authFlowType: AuthFlowType.implicit));
  final AuthResponse auth = await client.auth
      .signInWithPassword(email: email, password: password);
  log(<String, dynamic>{'role': role, 'signed_in': auth.user?.id});

  final List<Completer<void>> subscribed = <Completer<void>>[];
  final List<RealtimeChannel> channels = <RealtimeChannel>[];

  void watch(String table) {
    final Completer<void> ready = Completer<void>();
    subscribed.add(ready);
    final RealtimeChannel ch = client.channel('probe-$role-$table-${DateTime.now().microsecondsSinceEpoch}');
    ch.onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: table,
      callback: (PostgresChangePayload p) {
        final Map<String, dynamic> record =
            p.eventType == PostgresChangeEvent.delete ? p.oldRecord : p.newRecord;
        log(<String, dynamic>{
          'role': role,
          'table': table,
          'event': p.eventType.name,
          'row': record,
        });
      },
    );
    ch.subscribe((RealtimeSubscribeStatus status, Object? error) {
      log(<String, dynamic>{'role': role, 'channel': table, 'status': status.name, 'error': '$error'});
      if (status == RealtimeSubscribeStatus.subscribed && !ready.isCompleted) ready.complete();
    });
    channels.add(ch);
  }

  watch('products');
  watch('orders');
  if (role == 'vendor') watch('order_items');

  // Wait until both channels are live before touching anything.
  await Future.wait(subscribed.map((Completer<void> c) => c.future.timeout(
      const Duration(seconds: 15),
      onTimeout: () => log(<String, dynamic>{'role': role, 'note': 'subscribe timeout'}))));
  log(<String, dynamic>{'role': role, 'ready': true});

  await Future<void>.delayed(const Duration(seconds: 3));

  if (role == 'vendor') {
    // A price and a colour change, the two things he said he could not do.
    final dynamic res = await client.from('products').update(
      <String, dynamic>{
        'p_price': '1999',
        'p_colors': <int>[4280391411, 4278190080],
      },
    ).eq('id', productId).select();
    log(<String, dynamic>{'role': role, 'wrote': 'product price+colour', 'rows': '${(res as List).length}'});
  } else {
    // One order with one line, which also moves the product's stock.
    final String orderId = 'probe-order-${DateTime.now().millisecondsSinceEpoch}';
    await client.from('orders').insert(<String, dynamic>{
      'id': orderId,
      'order_code': orderId,
      'order_date': DateTime.now().toUtc().toIso8601String(),
      'order_by': auth.user!.id,
      'order_by_name': 'Probe Shopper',
      'order_by_email': email,
      'total_amount': '1999',
      'payment_method': 'Cash on Delivery',
      'payment_status': 'unpaid',
    });
    await client.from('order_items').insert(<String, dynamic>{
      'order_id': orderId,
      'vendor_id': vendorId,
      'order_by': auth.user!.id,
      'position': 0,
      'title': 'Probe line',
      'qty': 1,
      't_price': '1999',
      'product_id': productId,
    });
    log(<String, dynamic>{'role': role, 'wrote': 'order $orderId'});
  }

  await Future<void>.delayed(const Duration(seconds: 12));
  for (final RealtimeChannel ch in channels) {
    await client.removeChannel(ch);
  }
  await client.dispose();
  log(<String, dynamic>{'role': role, 'done': true});
  exit(0);
}
