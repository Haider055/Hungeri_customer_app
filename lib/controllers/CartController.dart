import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../Repositories/OrderRepository.dart';
import '../models/CartModel.dart';
import '../models/MenuModel.dart';
import '../models/OrderQuote.dart';
import '../models/OrderTotals.dart';
import '../models/RestaurantModel.dart';
import '../services/ApiService.dart';
import '../services/checkout_attempt.dart';

/// Global, app-lifetime cart — registered once via InitialBinding so it
/// survives navigation between Home / Restaurant / Cart / Checkout.
///
/// Every price in the cart comes from the server (POST /orders/quote) and is
/// shown as-is — line prices, subtotal, delivery, platform fee, VAT, total.
/// The app does no price maths of its own: the quote is the same code that
/// prices the real order, and already knows packaging, promotions,
/// per-restaurant VAT, free-delivery deals and the pickup rule. The cart is
/// re-quoted whenever it or the delivery location changes.
class CartController extends GetxController {
  static CartController get to => Get.find<CartController>();

  final RxList<CartItem> items = <CartItem>[].obs;
  final Rxn<RestaurantModel> restaurant = Rxn<RestaurantModel>();

  final _orders = OrderRepository();

  /// The latest server price for the cart, or null before the first one.
  final Rxn<OrderQuote> quote = Rxn<OrderQuote>();
  final RxBool isQuoting = false.obs;

  /// Set when the last quote request failed (network etc.).
  final RxString quoteError = ''.obs;

  /// Promo code applied to this cart; empty for none. Deals without a code
  /// are applied by the server on its own.
  final RxString promoCode = ''.obs;

  /// Why the last code was refused, ready to show.
  final RxString promoError = ''.obs;

  /// 'delivery' or 'pickup'.
  final RxString orderType = 'delivery'.obs;
  bool get isPickup => orderType.value == 'pickup';

  /// The chosen slot, as the server gave it; null for as soon as possible.
  final RxnString scheduledFor = RxnString();

  /// Why the chosen time was dropped, ready to show.
  final RxString scheduleError = ''.obs;

  /// Note for the restaurant. Kept with the cart so that leaving checkout and
  /// coming back sends the same order.
  String orderNote = '';

  /// One-time key for placing this cart (see [CheckoutAttempt]).
  final CheckoutAttempt attempt = CheckoutAttempt();

  double? _lat;
  double? _lng;
  Timer? _debounce;
  int _quoteSeq = 0;
  Completer<void>? _pending;

  /// What [quote] was priced for (restaurant, items, location).
  String? _quotedFor;

  int get itemCount => items.fold(0, (s, i) => s + i.quantity);
  bool get isEmpty => items.isEmpty;

  String get _cartKey => jsonEncode([
        restaurant.value?.id,
        orderItemsPayload,
        _lat,
        _lng,
        promoCode.value,
        orderType.value,
        scheduledFor.value,
      ]);

  /// The quote, only if it was priced for exactly this cart and address —
  /// never an older cart's numbers. Null while a fresh one is on its way.
  OrderQuote? get currentQuote {
    final q = quote.value; // read first so Obx tracks it
    return q != null && _quotedFor == _cartKey ? q : null;
  }

  /// The bill, straight from the quote. Null until it has arrived.
  OrderTotals? get totals => currentQuote?.totals;

  /// `totals.subtotal`, or null while pricing.
  double? get subtotal => totals?.subtotal;

  /// `totals.total` — what the customer will pay — or null while pricing.
  double? get total => totals?.total;

  /// `lines[].line_total` for this cart line, or null while pricing.
  /// Lines come back in the order the items were sent.
  double? lineTotalFor(CartItem c) {
    final q = currentQuote;
    final i = items.indexOf(c);
    if (q == null || i < 0 || q.lines.length != items.length) return null;
    return q.lines[i].lineTotal;
  }

  /// False when the server says this cart can't be ordered right now.
  bool get canPlace => quote.value?.canPlace ?? true;
  String? get cannotPlaceReason => quote.value?.cannotPlaceReason;

  /// The `items` body shared by POST /orders/quote and POST /orders.
  List<Map<String, dynamic>> get orderItemsPayload => items.map((c) {
        final modifiers =
            c.selections.expand((s) => s.options.map((o) => o.id)).toList();
        final note = c.note?.trim() ?? '';
        return {
          'item': c.item.id,
          if (c.variant != null) 'variant': c.variant!.id,
          'quantity': c.quantity,
          if (note.isNotEmpty) 'notes': note,
          if (modifiers.isNotEmpty) 'modifiers': modifiers,
        };
      }).toList();

  @override
  void onInit() {
    super.onInit();
    _loadSavedLocation();
    // Re-price after every change, but only once the customer pauses.
    ever(items, (_) => _scheduleQuote());
    ever(restaurant, (_) => _scheduleQuote());
  }

  Future<void> _loadSavedLocation() async {
    final prefs = await SharedPreferences.getInstance();
    _lat ??= prefs.getDouble('current_lat');
    _lng ??= prefs.getDouble('current_lng');
  }

  /// The delivery point the quote should price (distance, delivery fee, and
  /// whether the restaurant delivers there at all).
  void setDeliveryLocation(double lat, double lng) {
    if (lat == 0 && lng == 0) return;
    if (lat == _lat && lng == _lng) return;
    _lat = lat;
    _lng = lng;
    _scheduleQuote(immediate: true);
  }

  /// Prices the cart with [code]. A refused code is dropped again and the
  /// reason lands in [promoError].
  Future<void> applyPromo(String code) {
    promoError.value = '';
    promoCode.value = code.trim();
    return refreshQuote();
  }

  void setType(String type) {
    if (type == orderType.value) return;
    orderType.value = type;
    refreshQuote();
  }

  void setTime(String? slot) {
    scheduleError.value = '';
    scheduledFor.value = slot;
    refreshQuote();
  }

  void removePromo() {
    promoError.value = '';
    promoCode.value = '';
    refreshQuote();
  }

  /// Ask the server for a fresh price now (e.g. when Checkout opens).
  Future<void> refreshQuote() {
    _scheduleQuote(immediate: true);
    return _pending?.future ?? Future.value();
  }

  /// Completes once any quote in flight has landed — so "Place order" never
  /// acts on a price for a cart that has since changed.
  Future<void> waitForQuote() => _pending?.future ?? Future.value();

  void _scheduleQuote({bool immediate = false}) {
    _debounce?.cancel();
    if (items.isEmpty || restaurant.value == null) {
      _quoteSeq++; // drop any reply still on its way
      quote.value = null;
      quoteError.value = '';
      isQuoting.value = false;
      _finishPending();
      return;
    }
    _pending ??= Completer<void>();
    isQuoting.value = true;
    _debounce = Timer(
        immediate ? Duration.zero : const Duration(milliseconds: 450),
        _fetchQuote);
  }

  Future<void> _fetchQuote() async {
    final seq = ++_quoteSeq;
    final r = restaurant.value;
    if (r == null || items.isEmpty) return;
    final pricedFor = _cartKey;
    try {
      final data = await _orders.quote(
        restaurantId: r.id,
        items: orderItemsPayload,
        type: orderType.value,
        latitude: isPickup ? null : _lat,
        longitude: isPickup ? null : _lng,
        scheduledFor: scheduledFor.value,
        promoCode: promoCode.value.isEmpty ? null : promoCode.value,
      );
      if (seq != _quoteSeq) return; // a newer request has replaced this one
      _quotedFor = pricedFor;
      quote.value = OrderQuote.fromJson(data);
      quoteError.value = '';
    } catch (e) {
      if (seq != _quoteSeq) return;
      // The code is the problem, not the cart: drop it and price without.
      final badCode = e is ApiException ? e.fieldError('promo_code') : null;
      if (badCode != null && promoCode.value.isNotEmpty) {
        promoCode.value = '';
        promoError.value = badCode;
        _scheduleQuote(immediate: true);
        return;
      }
      // A time that has passed, or that the new address can't make.
      final badTime = e is ApiException ? e.fieldError('scheduled_for') : null;
      if (badTime != null && scheduledFor.value != null) {
        scheduledFor.value = null;
        scheduleError.value = badTime;
        _scheduleQuote(immediate: true);
        return;
      }
      // A 422 means the cart itself was refused — show the server's words.
      quoteError.value = e is ApiException
          ? e.message
          : 'Could not update the price. Check your connection.';
      debugPrint('[Cart] quote failed: $e');
    } finally {
      if (seq == _quoteSeq) {
        isQuoting.value = false;
        _finishPending();
      }
    }
  }

  void _finishPending() {
    final p = _pending;
    _pending = null;
    if (p != null && !p.isCompleted) p.complete();
  }

  @override
  void onClose() {
    _debounce?.cancel();
    super.onClose();
  }

  int quantityOf(String menuItemId) {
    var qty = 0;
    for (final c in items) {
      if (c.item.id == menuItemId) qty += c.quantity;
    }
    return qty;
  }

  /// Prompts to clear the cart when adding from a different restaurant.
  /// Returns true if it's safe to proceed with the add.
  Future<bool> _ensureSameRestaurant(RestaurantModel r) async {
    if (items.isEmpty || restaurant.value?.id == r.id) {
      restaurant.value = r;
      return true;
    }
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Start a new order?'),
        content: Text(
          'Your cart has items from ${restaurant.value?.name ?? "another restaurant"}. '
          'Adding from ${r.name} will clear your current cart.',
        ),
        actions: [
          TextButton(
              onPressed: () => Get.back(result: false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Clear cart',
                style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      clear();
      restaurant.value = r;
      return true;
    }
    return false;
  }

  /// Answers false when the customer chose to keep their current cart.
  Future<bool> addItem(
    MenuItemModel item,
    RestaurantModel r, {
    int quantity = 1,
    String? note,
    MenuVariantModel? variant,
    List<SelectedOptionRound> selections = const [],
  }) async {
    final ok = await _ensureSameRestaurant(r);
    if (!ok) return false;

    final candidate = CartItem(
        item: item,
        variant: variant,
        quantity: quantity,
        note: note,
        selections: selections);
    final idx = items.indexWhere((c) =>
        c.item.id == item.id &&
        (c.note ?? '') == (note ?? '') &&
        c.customizationSignature == candidate.customizationSignature);
    if (idx >= 0) {
      items[idx].quantity += quantity;
      items.refresh();
    } else {
      items.add(candidate);
    }
    return true;
  }

  void increment(CartItem c) {
    c.quantity++;
    items.refresh();
  }

  void decrement(CartItem c) {
    if (c.quantity <= 1) {
      items.remove(c);
    } else {
      c.quantity--;
      items.refresh();
    }
  }

  void removeItem(CartItem c) => items.remove(c);

  void clear() {
    items.clear();
    restaurant.value = null;
    promoCode.value = '';
    promoError.value = '';
    orderNote = '';
    orderType.value = 'delivery';
    scheduledFor.value = null;
    scheduleError.value = '';
  }
}
