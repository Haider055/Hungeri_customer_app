import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:pusher_channels_flutter/pusher_channels_flutter.dart';

import '../utils/app_constants.dart';
import 'ApiService.dart';
import 'session_service.dart';

/// Called with the event name and what it carried.
typedef OrderEventHandler = void Function(
    String event, Map<String, dynamic> data);

/// Live order updates over Pusher Channels.
///
/// Each order has a private channel `private-orders.{order_id}` carrying
/// `order.updated` and `rider.location`. `order.updated` only says *that*
/// something changed, so listeners re-fetch GET /orders/{id};
/// `rider.location` carries the whole position. FCM covers the app being
/// closed.
///
/// One connection is shared by the whole app; [watchOrder] subscribes on
/// first use and unsubscribes when the last listener for an order cancels.
class RealtimeService {
  RealtimeService._();
  static final RealtimeService instance = RealtimeService._();

  final _pusher = PusherChannelsFlutter.getInstance();
  final _api = ApiService.instance;

  /// True while the socket is connected — callers can poll less often.
  final RxBool connected = false.obs;

  final Map<String, Set<OrderEventHandler>> _listeners = {};
  Future<void>? _initFuture;

  bool get _supported => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  /// Calls [onChange] with the event name ('order.updated' or
  /// 'rider.location') whenever this order changes. Returns a function that
  /// stops listening. Does nothing for guests or on unsupported platforms.
  Future<void Function()> watchOrder(
      String orderId, OrderEventHandler onChange) async {
    if (!_supported || orderId.isEmpty || !SessionService.to.isLoggedIn.value) {
      return () {};
    }
    final channel = 'private-orders.$orderId';
    final set = _listeners.putIfAbsent(channel, () => {});
    set.add(onChange);
    try {
      await _ensureConnected();
      if (set.length == 1) {
        await _pusher.subscribe(
          channelName: channel,
          onEvent: (dynamic e) {
            if (e is! PusherEvent) return;
            final name = _eventName(e.eventName);
            if (name == null) return; // pusher:* housekeeping events
            final data = _decode(e.data);
            for (final l in List.of(
                _listeners[channel] ?? const <OrderEventHandler>{})) {
              l(name, data);
            }
          },
        );
      }
    } catch (e) {
      debugPrint('[Realtime] subscribe $channel failed: $e');
    }
    return () => _unwatch(channel, onChange);
  }

  Future<void> _unwatch(
      String channel, OrderEventHandler onChange) async {
    final set = _listeners[channel];
    if (set == null) return;
    set.remove(onChange);
    if (set.isNotEmpty) return;
    _listeners.remove(channel);
    try {
      await _pusher.unsubscribe(channelName: channel);
    } catch (e) {
      debugPrint('[Realtime] unsubscribe $channel failed: $e');
    }
  }

  /// 'order.updated' / 'rider.location', also when Laravel sends them with
  /// a leading dot or a class-name prefix. Null for anything else.
  static String? _eventName(String raw) {
    if (raw.startsWith('pusher')) return null;
    if (raw.endsWith('order.updated') || raw.endsWith('OrderUpdated')) {
      return 'order.updated';
    }
    if (raw.endsWith('rider.location') || raw.endsWith('RiderLocation')) {
      return 'rider.location';
    }
    return raw;
  }

  /// Event data arrives as JSON text (Android) or already decoded.
  static Map<String, dynamic> _decode(dynamic data) {
    try {
      final v = data is String ? jsonDecode(data) : data;
      if (v is Map) return v.cast<String, dynamic>();
    } catch (_) {}
    return const {};
  }

  Future<void> _ensureConnected() => _initFuture ??= _init().catchError((e) {
        _initFuture = null; // let the next watcher try again
        throw e;
      });

  Future<void> _init() async {
    await _pusher.init(
      apiKey: AppConstants.pusherKey,
      cluster: AppConstants.pusherCluster,
      useTLS: true,
      onAuthorizer: _authorize,
      onConnectionStateChange: (current, previous) {
        debugPrint('[Realtime] $previous -> $current');
        connected.value = current.toUpperCase() == 'CONNECTED';
      },
      onSubscriptionError: (message, error) =>
          debugPrint('[Realtime] subscription error: $message $error'),
      onError: (message, code, error) =>
          debugPrint('[Realtime] error $code: $message'),
    );
    await _pusher.connect();
  }

  /// Private channels are signed by the API with the customer's token.
  /// Returns `{ "auth": "key:signature" }`, as Pusher expects — strings
  /// only, and null without a signature (the iOS plugin force-casts it to
  /// [String: String] and would crash on anything else).
  Future<Map<String, String>?> _authorize(
      String channelName, String socketId, dynamic options) async {
    try {
      final res = await _api.post(AppConstants.broadcastingAuthUrl, {
        'socket_id': socketId,
        'channel_name': channelName,
      });
      if (res is! Map || res['auth'] is! String) {
        debugPrint('[Realtime] auth for $channelName: no signature');
        return null;
      }
      return {
        'auth': res['auth'] as String,
        if (res['channel_data'] is String)
          'channel_data': res['channel_data'] as String,
      };
    } catch (e) {
      debugPrint('[Realtime] auth for $channelName failed: $e');
      return null;
    }
  }

  /// On sign-out: drop every subscription and close the socket.
  Future<void> disconnect() async {
    if (!_supported || _initFuture == null) return;
    final channels = _listeners.keys.toList();
    _listeners.clear();
    try {
      for (final c in channels) {
        await _pusher.unsubscribe(channelName: c);
      }
      await _pusher.disconnect();
    } catch (e) {
      debugPrint('[Realtime] disconnect failed: $e');
    }
    _initFuture = null;
    connected.value = false;
  }
}
