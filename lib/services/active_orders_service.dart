import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../Repositories/OrderRepository.dart';
import '../models/OrderModel.dart';
import 'session_service.dart';

/// Tracks the customer's in-progress orders and enforces the queue limit:
/// at most [maxActive] orders may be in progress at once; a new one can be
/// placed only after one of them is delivered, declined or cancelled.
///
/// Browsing, menus and the cart are never blocked — only placing an order.
///
/// The list is kept in SharedPreferences too, so the limit still holds when
/// the app restarts offline or the server can't be reached. The server
/// (GET /orders) is the source of truth whenever it answers.
class ActiveOrdersService extends GetxService with WidgetsBindingObserver {
  static ActiveOrdersService get to => Get.find<ActiveOrdersService>();

  static const int maxActive = 2;
  static const String _prefsKey = 'active_orders';
  static const Duration _pollEvery = Duration(seconds: 45);

  final _repo = OrderRepository();

  /// Raw order JSON as last seen — persisted as-is.
  final RxList<Map<String, dynamic>> _raw = <Map<String, dynamic>>[].obs;

  /// Newest in-progress order, or null — for single-banner UIs.
  final Rxn<OrderModel> newest = Rxn<OrderModel>();

  final RxBool isRefreshing = false.obs;
  Timer? _poll;
  bool _inForeground = true;

  /// In-progress orders, newest first.
  List<OrderModel> get orders => _raw.map(OrderModel.fromJson).toList();
  int get count => _raw.length;
  bool get canPlaceOrder => _raw.length < maxActive;

  String get limitMessage =>
      'You already have $maxActive orders in progress. You can place a new '
      'order once one of them is delivered or cancelled.';

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    ever(_raw, (_) {
      newest.value = _raw.isEmpty ? null : OrderModel.fromJson(_raw.first);
      _schedulePoll();
    });
    _loadLocal().then((_) => refresh());
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _poll?.cancel();
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _inForeground = state == AppLifecycleState.resumed;
    if (_inForeground) {
      refresh();
    } else {
      _poll?.cancel();
    }
  }

  // ── Server sync ───────────────────────────────────────────

  /// Re-reads the order list from the server. Returns false (and keeps the
  /// local list) when the server can't be reached.
  Future<bool> refresh() async {
    // Guests have no orders on the server to ask about.
    if (!SessionService.to.isLoggedIn.value) return false;
    if (isRefreshing.value) return false;
    isRefreshing.value = true;
    try {
      final data = await _repo.getOrders();
      await syncFrom(data);
      return true;
    } catch (e) {
      debugPrint('[ActiveOrders] refresh failed, keeping local list: $e');
      return false;
    } finally {
      isRefreshing.value = false;
      _schedulePoll();
    }
  }

  /// Replace the active list from a fetched GET /orders page, so screens
  /// that already loaded orders don't need a second request.
  Future<void> syncFrom(List<Map<String, dynamic>> allOrders) async {
    final active = allOrders
        .where((o) => OrderModel.fromJson(o).isActive)
        .toList()
      ..sort((a, b) => OrderModel.fromJson(b)
          .createdAt
          .compareTo(OrderModel.fromJson(a).createdAt));
    _raw.assignAll(active);
    await _saveLocal();
  }

  /// Record a just-placed order (the POST /orders answer) before the next
  /// sync, so the limit applies immediately even if the app goes offline.
  Future<void> add(Map<String, dynamic> order) async {
    final id = order['id']?.toString();
    _raw.removeWhere((o) => o['id']?.toString() == id);
    _raw.insert(0, order);
    await _saveLocal();
  }

  /// Update one order after its detail screen fetched it fresh.
  Future<void> updateOrder(Map<String, dynamic> order) async {
    final id = order['id']?.toString();
    final i = _raw.indexWhere((o) => o['id']?.toString() == id);
    final active = OrderModel.fromJson(order).isActive;
    if (i >= 0 && !active) {
      _raw.removeAt(i);
    } else if (i >= 0) {
      _raw[i] = order;
    } else if (active) {
      _raw.insert(0, order);
    } else {
      return;
    }
    await _saveLocal();
  }

  /// The check to run right before placing an order: asks the server first
  /// so a just-finished order frees its slot, else trusts the local list.
  Future<bool> ensureCanPlace() async {
    await refresh();
    return canPlaceOrder;
  }

  // ── Polling while orders are in progress ──────────────────

  void _schedulePoll() {
    _poll?.cancel();
    if (_raw.isEmpty || !_inForeground) return;
    _poll = Timer(_pollEvery, refresh);
  }

  // ── Local persistence ─────────────────────────────────────

  Future<void> _loadLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final s = prefs.getString(_prefsKey);
      if (s == null) return;
      final list = (jsonDecode(s) as List)
          .whereType<Map>()
          .map((e) => e.cast<String, dynamic>())
          .where((o) => OrderModel.fromJson(o).isActive)
          .toList();
      _raw.assignAll(list);
    } catch (e) {
      debugPrint('[ActiveOrders] could not read local list: $e');
    }
  }

  Future<void> _saveLocal() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, jsonEncode(_raw.toList()));
  }

  /// Forget everything — call on sign-out so the next account starts clean.
  Future<void> clear() async {
    _raw.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefsKey);
  }
}

/// Explains why a new order can't be placed yet. Used by the cart and
/// checkout.
Future<void> showOrderLimitDialog() async {
  final service = ActiveOrdersService.to;
  await Get.dialog(
    AlertDialog(
      title: const Text('Order limit reached'),
      content: Text(service.limitMessage),
      actions: [
        TextButton(onPressed: Get.back, child: const Text('OK')),
      ],
    ),
  );
}

/// Inline banner shown in the cart / checkout while the limit is reached.
class OrderLimitNotice extends StatelessWidget {
  const OrderLimitNotice({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: Colors.red.shade400, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              ActiveOrdersService.to.limitMessage,
              style: TextStyle(fontSize: 12.5, color: Colors.red.shade700),
            ),
          ),
        ],
      ),
    );
  }
}
