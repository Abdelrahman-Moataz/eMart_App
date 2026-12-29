import 'dart:async';

import 'package:emart/consts/consts.dart';
import 'package:emart/l10n/tr.dart';
import 'package:emart/services/store.dart';
import 'package:emart/views/chat_screen/chat_screen.dart';
import 'package:emart/views/order_screen/orders_details.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:velocity_x/velocity_x.dart';

/// Notifications: asking for them, keeping the phone's address on file, and
/// taking the person to the right screen when one is tapped.
///
/// Three states have to be handled separately, because the phone treats them
/// differently:
///   * the app is open - the system shows nothing on its own, so this file
///     draws the notice itself;
///   * the app is in the background - the system draws it, and tapping it runs
///     the tap handler;
///   * the app was closed - the same, and the message that opened the app is
///     handed over once, at start-up.
class Push {
  Push._();

  static const String channelId = 'ordbek';
  static const String channelName = 'Ordbek';

  static final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();

  /// The token this device is registered under, so sign-out can remove exactly
  /// that row.
  static String? _token;

  static bool _started = false;

  /// Whether the person has allowed notifications on this phone.
  static Future<bool> allowed() async {
    try {
      final NotificationSettings s =
          await FirebaseMessaging.instance.getNotificationSettings();
      return s.authorizationStatus == AuthorizationStatus.authorized ||
          s.authorizationStatus == AuthorizationStatus.provisional;
    } catch (_) {
      return false;
    }
  }

  /// Asking the system for permission, once, at first open.
  ///
  /// Android 13 and later show a real dialog here; older versions answer
  /// without asking. The answer is remembered by the phone, so this is safe to
  /// call on every start.
  static Future<bool> ask() async {
    try {
      final NotificationSettings s = await FirebaseMessaging.instance
          .requestPermission(alert: true, badge: true, sound: true);
      return s.authorizationStatus == AuthorizationStatus.authorized ||
          s.authorizationStatus == AuthorizationStatus.provisional;
    } catch (_) {
      return false;
    }
  }

  /// Start-up: the channel, the handlers, the token, and the message that
  /// opened the app if it was closed.
  static Future<void> start({bool askNow = true}) async {
    if (_started) return;
    _started = true;
    try {
      await _local.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
        onDidReceiveNotificationResponse: (NotificationResponse r) {
          final String? payload = r.payload;
          if (payload != null && payload.isNotEmpty) _open(payload);
        },
      );
      await _local
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(const AndroidNotificationChannel(
            channelId,
            channelName,
            importance: Importance.high,
          ));

      if (askNow) await ask();

      FirebaseMessaging.onMessage.listen(_showForeground);
      FirebaseMessaging.onMessageOpenedApp.listen(_fromMessage);

      // A notification that was tapped while the app was closed is delivered
      // here, once, at start-up.
      final RemoteMessage? opened = await FirebaseMessaging.instance
          .getInitialMessage()
          .timeout(const Duration(seconds: 3), onTimeout: () => null);
      if (opened != null) {
        // After the first screen exists, so navigation has somewhere to go.
        Future<void>.delayed(const Duration(milliseconds: 600),
            () => _fromMessage(opened));
      }

      await saveToken();
      FirebaseMessaging.instance.onTokenRefresh.listen((String token) {
        _writeToken(token);
      });

      // The app can start before the saved session is restored, and the token
      // cannot be written without an account. So it is written again the moment
      // a session appears: that is what was missing when the shopper's phone
      // never registered.
      supabase.auth.onAuthStateChange.listen((AuthState state) {
        if (state.event == AuthChangeEvent.signedIn ||
            state.event == AuthChangeEvent.tokenRefreshed) {
          saveToken();
        }
      });
    } catch (error) {
      // A build without Firebase config must still open: notifications are an
      // extra, the shop is not.
      debugPrint('push: not started ($error)');
    }
  }

  /// The settings row: says where notifications stand and asks again when they
  /// are off. Android remembers a refusal, so this reports honestly instead of
  /// pretending a second ask will always show the dialog.
  static Future<void> askFromSettings(BuildContext context) async {
    final bool on = await ask();
    VxToast.show(context,
        msg: on
            ? tr('Notifications are on')
            : tr('Notifications are off. Allow them in the phone settings.'));
  }

  /// The device's address, written against the signed-in account.
  static Future<void> saveToken() async {
    try {
      final String? token = await FirebaseMessaging.instance.getToken();
      if (token == null) return;
      _token = token;
      await _writeToken(token);
    } catch (error) {
      debugPrint('push: no token ($error)');
    }
  }

  static Future<void> _writeToken(String token) async {
    final String? uid = currentUserId;
    if (uid == null) return;
    try {
      await Store.saveDeviceToken(uid: uid, token: token);
    } catch (error) {
      debugPrint('push: token not saved ($error)');
    }
  }

  /// Sign-out: this phone stops receiving the account's notifications.
  static Future<void> forgetToken() async {
    try {
      final String? token = _token ?? await FirebaseMessaging.instance.getToken();
      if (token != null) await Store.removeDeviceToken(token);
      await FirebaseMessaging.instance.deleteToken();
    } catch (error) {
      debugPrint('push: token not removed ($error)');
    }
    _token = null;
  }

  /// A message that arrived with the app open. The system does not draw these,
  /// so it is drawn here.
  static Future<void> _showForeground(RemoteMessage m) async {
    final RemoteNotification? n = m.notification;
    final String title = n?.title ?? '${m.data['title'] ?? tr('Ordbek')}';
    final String body = n?.body ?? '${m.data['body'] ?? ''}';
    if (title.isEmpty && body.isEmpty) return;
    await _local.show(
      id: m.hashCode,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      payload: _payloadOf(m),
    );
  }

  static String _payloadOf(RemoteMessage m) {
    final String type = '${m.data['type'] ?? ''}';
    final String id = '${m.data['id'] ?? ''}';
    return '$type|$id';
  }

  static void _fromMessage(RemoteMessage m) => _open(_payloadOf(m));

  /// Where a tapped notification should go, as `type:id`. Split out so the
  /// routing can be tested without a phone.
  static String routeFor(String payload) {
    final List<String> parts = payload.split('|');
    final String type = parts.isNotEmpty ? parts[0] : '';
    final String id = parts.length > 1 ? parts[1] : '';
    if (type == 'chat') return 'chat:$id';
    if (type == 'order') return 'order:$id';
    return 'home:';
  }

  /// `type|id`: a chat opens the conversation, an order opens the order.
  static void _open(String payload) {
    final List<String> parts = payload.split('|');
    final String type = parts.isNotEmpty ? parts[0] : '';
    final String id = parts.length > 1 ? parts[1] : '';
    if (type == 'chat') {
      Get.to(() => const ChatScreen());
    } else if (type == 'order') {
      Get.to(() => OrdersDetails(data: <String, dynamic>{'order_code': id}));
    }
  }
}

/// A message that arrives while the app is not running is handled in its own
/// isolate, so it needs a top-level function.
@pragma('vm:entry-point')
Future<void> pushBackgroundHandler(RemoteMessage message) async {}
