import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/OrderModel.dart';
import '../Repositories/OrderRepository.dart';
import '../services/ApiService.dart';
import '../services/active_orders_service.dart';
import '../services/realtime_service.dart';
import '../services/reorder.dart';
import '../screens/OrderIssuesScreen.dart';
import '../screens/RateOrderScreen.dart';

class OrderDetailController extends GetxController {
  final String orderId;
  final OrderModel? initial;
  OrderDetailController(this.orderId, {this.initial});

  /// Live updates arrive over the socket (private-orders.{id}).
  /// `order.updated` only says *that* the order changed, so it triggers a
  /// re-fetch of GET /orders/{id}; `rider.location` moves the rider as is.
  /// Polling stays as a fallback: every 15 s while the
  /// socket is down, at most once a minute while it's up.
  static const Duration _pollTick = Duration(seconds: 15);
  static const Duration _pollWhileLive = Duration(seconds: 60);

  /// Events can come in bursts — re-fetch at most this often.
  static const Duration _minGap = Duration(seconds: 3);

  final Rxn<OrderModel> order = Rxn<OrderModel>();
  final _repo = OrderRepository();
  final RxBool isLoading = true.obs;
  final RxString error = ''.obs;
  final RxBool isCancelling = false.obs;
  Timer? _poll;
  Timer? _eventFetch;
  bool _fetching = false;
  DateTime _lastFetch = DateTime.fromMillisecondsSinceEpoch(0);
  void Function()? _stopWatching;
  bool _closed = false;

  @override
  void onInit() {
    super.onInit();
    _load();
  }

  Future<void> _load() async {
    // Show the order already fetched by the list, then refresh from the API.
    if (initial != null) {
      order.value = initial;
      isLoading.value = false;
    }
    try {
      if (initial == null) isLoading.value = true;
      error.value = '';
      await _fetch();
    } catch (e) {
      if (order.value != null) return;
      error.value = e is ApiException ? e.message : 'Could not load order details.';
    } finally {
      isLoading.value = false;
      _schedulePoll();
      _watchLive();
    }
  }

  Future<void> _fetch() async {
    _lastFetch = DateTime.now();
    final data = await _repo.getOrder(orderId);
    if (_closed) return;
    order.value = OrderModel.fromJson(data);
    // Frees a queue slot as soon as this order is seen finished.
    ActiveOrdersService.to.updateOrder(data);
    if (order.value?.isActive != true) _stopLive();
  }

  Future<void> _watchLive() async {
    if (order.value?.isActive != true || _stopWatching != null) return;
    final stop = await RealtimeService.instance.watchOrder(orderId, (event, data) {
      debugPrint('[OrderDetail] live: $event');
      final current = order.value;
      final rider = current?.rider;
      if (event == 'rider.location' &&
          rider != null &&
          data['latitude'] != null) {
        order.value = current!.withRider(rider.movedTo(data));
        return;
      }
      _fetchSoon();
    });
    if (_closed) {
      stop();
    } else {
      _stopWatching = stop;
    }
  }

  /// Re-fetch after a socket event, throttled to one per [_minGap].
  void _fetchSoon() {
    if (_eventFetch?.isActive == true) return;
    final wait = _minGap - DateTime.now().difference(_lastFetch);
    _eventFetch = Timer(wait.isNegative ? Duration.zero : wait, _quietFetch);
  }

  Future<void> _quietFetch() async {
    if (_fetching || _closed) return;
    _fetching = true;
    try {
      await _fetch();
    } catch (e) {
      debugPrint('[OrderDetail] refresh failed: $e');
    } finally {
      _fetching = false;
    }
  }

  void _stopLive() {
    _poll?.cancel();
    _stopWatching?.call();
    _stopWatching = null;
  }

  /// Pull-to-refresh.
  Future<void> refreshOrder() async {
    try {
      await _fetch();
    } catch (e) {
      debugPrint('[OrderDetail] refresh failed: $e');
    }
  }

  void _schedulePoll() {
    _poll?.cancel();
    if (order.value?.isActive != true) return;
    _poll = Timer.periodic(_pollTick, (_) {
      final live = RealtimeService.instance.connected.value &&
          _stopWatching != null;
      final since = DateTime.now().difference(_lastFetch);
      if (live && since < _pollWhileLive) return;
      _quietFetch();
    });
  }

  /// Cancels while the restaurant hasn't answered. If it answered in the
  /// meantime the server refuses, and the order is read again.
  Future<void> cancelOrder() async {
    if (isCancelling.value || order.value?.canCancel != true) return;
    final reason = TextEditingController();
    final confirmed = await Get.dialog<bool>(AlertDialog(
      title: const Text('Cancel this order?'),
      content: TextField(
        controller: reason,
        maxLength: 300,
        decoration: const InputDecoration(hintText: 'Reason (optional)'),
      ),
      actions: [
        TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Keep order')),
        TextButton(
          onPressed: () => Get.back(result: true),
          child:
              const Text('Cancel order', style: TextStyle(color: Colors.red)),
        ),
      ],
    ));
    if (confirmed != true) return;

    isCancelling.value = true;
    try {
      final data =
          await _repo.cancelOrder(orderId, reason: reason.text.trim());
      if (_closed) return;
      order.value = OrderModel.fromJson(data);
      ActiveOrdersService.to.updateOrder(data);
      _stopLive();
    } on ApiException catch (e) {
      Get.snackbar('Could not cancel', e.message,
          snackPosition: SnackPosition.BOTTOM);
      await refreshOrder();
    } finally {
      isCancelling.value = false;
    }
  }

  final RxBool isReordering = false.obs;

  Future<void> orderAgain() async {
    if (isReordering.value) return;
    isReordering.value = true;
    await reorder(orderId);
    isReordering.value = false;
  }

  Future<void> rate() async {
    final saved =
        await Get.to<bool>(() => RateOrderScreen(order: order.value!));
    if (saved == true) await refreshOrder();
  }

  Future<void> openIssues() async {
    await Get.to(() => OrderIssuesScreen(order: order.value!));
    await refreshOrder();
  }

  Future<void> callRider() async {
    final phone = order.value?.rider?.phone;
    if (phone == null) return;
    final uri = Uri(scheme: 'tel', path: phone.replaceAll(' ', ''));
    if (!await launchUrl(uri)) {
      Get.snackbar('Could not start the call', phone,
          snackPosition: SnackPosition.BOTTOM);
    }
  }

  @override
  void onClose() {
    _closed = true;
    _eventFetch?.cancel();
    _stopLive();
    super.onClose();
  }
}
