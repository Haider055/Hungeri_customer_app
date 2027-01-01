import 'dart:async';
import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';

import '../routes/app_routes.dart';
import 'ApiService.dart';
import 'inbox_service.dart';
import 'session_service.dart';

/// Push notifications for the customer app.
///
///  • [init] once at app start: listens for token rotation, foreground
///    messages and taps. The Android channel "orders" (high importance) is
///    created natively in MainActivity before Flutter starts.
///  • [register] right after every sign-in (and on launch when signed in):
///    asks permission, then POST /devices. Registering the same token again
///    is fine — the server answers 200 and moves it to this account.
///  • [unregister] before signing out: DELETE /devices.
class FcmService {
  FcmService._();
  static final FcmService instance = FcmService._();

  final _api = ApiService.instance;
  FirebaseMessaging get _fm => FirebaseMessaging.instance;

  /// Shows pushes as system notifications while the app is open on Android.
  final _local = FlutterLocalNotificationsPlugin();

  /// The token last sent to POST /devices, so sign-out can remove it.
  String? _registeredToken;
  bool _started = false;

  bool get _supported => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  /// Platform name for the API: 'android', 'ios' or 'web'.
  String get deviceType =>
      kIsWeb ? 'web' : (Platform.isIOS ? 'ios' : 'android');

  /// The current FCM token, or null if it isn't available (web, no APNs on
  /// iOS, or a failure). Never throws — safe to call inline from sign-in,
  /// where it's sent as `token` so the server can register this device.
  Future<String?> currentToken() async {
    if (!_supported) return null;
    try {
      return await _token().timeout(const Duration(seconds: 6));
    } catch (e) {
      debugPrint('[FCM] token fetch for sign-in failed: $e');
      return null;
    }
  }

  Future<void> init() async {
    if (_started || !_supported) return;
    _started = true;
    try {
      // iOS: show order pushes as banners while the app is open too.
      await _fm.setForegroundNotificationPresentationOptions(
          alert: true, badge: true, sound: true);

      // Android: tapping a foreground notification opens the order. The
      // payload is the order id, or empty when the push has none.
      if (Platform.isAndroid) {
        await _local.initialize(
          settings: const InitializationSettings(
            android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          ),
          onDidReceiveNotificationResponse: (r) =>
              _openOrder(r.payload),
        );
      }

      _fm.onTokenRefresh.listen((token) {
        if (SessionService.to.isLoggedIn.value) _send(token);
      });
      FirebaseMessaging.onMessage.listen(_onForeground);
      FirebaseMessaging.onMessageOpenedApp.listen(_onTap);
      final initial = await _fm.getInitialMessage();
      if (initial != null) {
        // Let the splash finish routing before opening the order.
        Future.delayed(const Duration(seconds: 3), () => _onTap(initial));
      }
    } catch (e) {
      debugPrint('[FCM] init failed: $e');
    }
  }

  /// Registers this phone's FCM token with the signed-in account. Never
  /// throws — push is not worth failing a sign-in over.
  Future<void> register() async {
    if (!_supported) return;
    try {
      final settings = await _fm.requestPermission(
          alert: true, badge: true, sound: true);
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        debugPrint('[FCM] notifications denied by the customer');
      }
      final token = await _token();
      if (token != null) await _send(token);
    } catch (e) {
      debugPrint('[FCM] register failed: $e');
    }
  }

  /// DELETE /devices — call while the sign-in token is still valid.
  Future<void> unregister() async {
    if (!_supported) return;
    try {
      final token = _registeredToken ??
          await _token().timeout(const Duration(seconds: 5));
      if (token == null) return;
      await _api.delete('/devices', {'token': token});
      _registeredToken = null;
    } catch (e) {
      debugPrint('[FCM] unregister failed: $e');
    }
  }

  // ── Internals ─────────────────────────────────────────────

  Future<String?> _token() async {
    if (Platform.isIOS) {
      // FCM needs the APNs token first; it can take a moment to arrive and
      // is missing without the Push Notifications capability.
      var apns = await _fm.getAPNSToken();
      for (var i = 0; apns == null && i < 5; i++) {
        await Future.delayed(const Duration(seconds: 1));
        apns = await _fm.getAPNSToken();
      }
      if (apns == null) {
        debugPrint('[FCM] no APNs token — push is off on this iPhone');
        return null;
      }
    }
    return _fm.getToken();
  }

  Future<void> _send(String token) async {
    try {
      // Unlike /vendor and /rider, this route doesn't say which app is
      // calling, so the body does.
      await _api.post('/devices', {
        'token': token,
        'platform': Platform.isIOS ? 'ios' : 'android',
        'app': 'customer',
      });
      _registeredToken = token;
      debugPrint('[FCM] device registered');
    } catch (e) {
      debugPrint('[FCM] POST /devices failed: $e');
    }
  }

  /// Android shows nothing for a push while the app is open, so post it as
  /// a system notification on the "orders" channel (heads-up, with sound).
  /// iOS already shows a banner (see [init]).
  Future<void> _onForeground(RemoteMessage m) async {
    if (Get.isRegistered<InboxService>()) InboxService.to.refresh();
    if (!Platform.isAndroid) return;
    final n = m.notification;
    final title = n?.title ?? m.data['title']?.toString();
    final body = n?.body ?? m.data['body']?.toString();
    if (title == null && body == null) return;
    try {
      await _local.show(
        // Android needs a 32-bit id; one per message so they don't replace
        // each other.
        id: (m.messageId ?? '${DateTime.now().microsecondsSinceEpoch}')
                .hashCode &
            0x7fffffff,
        title: title ?? 'Hungeri',
        body: body ?? '',
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'orders', // created in MainActivity
            'Order updates',
            channelDescription: 'Updates about the orders you place',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        payload: _orderId(m) ?? '',
      );
    } catch (e) {
      debugPrint('[FCM] foreground notification failed: $e');
    }
  }

  /// A tapped order push opens that order.
  void _onTap(RemoteMessage m) => _openOrder(_orderId(m));

  String? _orderId(RemoteMessage m) =>
      (m.data['order_id'] ?? m.data['orderId'])?.toString();

  void _openOrder(String? id) {
    if (id == null || id.isEmpty) return;
    if (!SessionService.to.isLoggedIn.value) return;
    Get.toNamed(AppRoutes.orderDetail, arguments: id);
  }
}
