import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../routes/app_routes.dart';
import '../Repositories/OrderRepository.dart';
import '../services/ApiService.dart';
import '../services/active_orders_service.dart';
import '../services/session_service.dart';
import 'CartController.dart';

class CheckoutController extends GetxController {
  final CartController cart = Get.find<CartController>();
  final ActiveOrdersService activeOrders = ActiveOrdersService.to;
  final _repo = OrderRepository();

  final RxString paymentMethod = 'cod'.obs; // cod | card (card disabled — MVP)
  final RxBool isPlacingOrder = false.obs;
  late final TextEditingController instructionsController =
      TextEditingController(text: cart.orderNote)
        ..addListener(() => cart.orderNote = instructionsController.text);
  final TextEditingController promoController = TextEditingController();

  // Empty until the customer has picked a location — no made-up default.
  final RxString deliveryAddress = ''.obs;
  final RxString deliveryCity = ''.obs;
  final RxDouble lat = 0.0.obs;
  final RxDouble lng = 0.0.obs;

  bool get hasAddress =>
      deliveryAddress.value.isNotEmpty && (lat.value != 0 || lng.value != 0);

  @override
  void onInit() {
    super.onInit();
    cart.attempt.open();
    _loadAddress();
  }

  Future<void> _loadAddress() async {
    final prefs = await SharedPreferences.getInstance();
    deliveryAddress.value = prefs.getString('current_address') ?? '';
    deliveryCity.value = prefs.getString('current_city') ?? '';
    lat.value = prefs.getDouble('current_lat') ?? 0.0;
    lng.value = prefs.getDouble('current_lng') ?? 0.0;
    _priceForAddress();
  }

  /// Re-price the cart for the chosen address (delivery fee, and whether
  /// the restaurant delivers there), or just refresh it if there's none.
  void _priceForAddress() {
    if (hasAddress) {
      cart.setDeliveryLocation(lat.value, lng.value);
    }
    cart.refreshQuote();
  }

  Future<void> changeAddress() async {
    final result = await Get.toNamed(AppRoutes.locationPicker);
    if (result is Map) {
      deliveryAddress.value = result['address'] ?? deliveryAddress.value;
      deliveryCity.value = result['city'] ?? deliveryCity.value;
      lat.value = result['lat'] ?? lat.value;
      lng.value = result['lng'] ?? lng.value;
      _priceForAddress();
    }
  }

  Future<void> applyPromo([String? code]) async {
    final c = (code ?? promoController.text).trim();
    if (c.isEmpty) return;
    Get.focusScope?.unfocus();
    await cart.applyPromo(c);
    if (cart.promoCode.value.isNotEmpty) promoController.clear();
  }

  void setPaymentMethod(String method) => paymentMethod.value = method;

  Future<void> placeOrder() async {
    if (cart.items.isEmpty || isPlacingOrder.value) return;
    if (!await SessionService.to.ensureSignedIn()) return;
    if (!hasAddress) {
      Get.snackbar('Add a delivery address',
          'Choose where we should deliver this order.',
          snackPosition: SnackPosition.BOTTOM);
      await changeAddress();
      if (!hasAddress) return;
    }
    isPlacingOrder.value = true;
    try {
      final body = _orderBody();

      // Sent before with no answer: it may already be an order, so go
      // straight to asking the server again with the same key. The checks
      // below would count that order against the limit.
      if (!cart.attempt.isUnconfirmed(body)) {
        // Queue limit: re-check with the server (falls back to the local
        // list) right before placing, so a just-finished order frees its
        // slot.
        if (!await activeOrders.ensureCanPlace()) {
          await showOrderLimitDialog();
          return;
        }

        // Never place on a price for a cart that has since changed, and stop
        // here if the server has already said this order can't go through.
        await cart.waitForQuote();
        if (cart.total == null) {
          Get.snackbar('Price not ready',
              'We couldn\'t price this order yet. Please try again.',
              snackPosition: SnackPosition.BOTTOM);
          cart.refreshQuote();
          return;
        }
        if (!cart.canPlace) {
          Get.snackbar('Can\'t place this order',
              cart.cannotPlaceReason ?? 'Please review your cart.',
              snackPosition: SnackPosition.BOTTOM);
          return;
        }
      }

      final order = await _send(_orderBody());

      // The confirmation screen shows the quote's delivery estimate; the
      // new order has no prep time until the restaurant accepts.
      final minutes = cart.quote.value?.delivery?['delivery_minutes'];
      if (minutes != null) order.putIfAbsent('delivery_minutes', () => minutes);

      await activeOrders.add(order);
      cart.attempt.finish();
      cart.clear();

      Get.offNamedUntil(
        AppRoutes.orderSuccess,
        ModalRoute.withName(AppRoutes.home),
        arguments: order,
      );
    } on ApiException catch (e) {
      if (_noAnswer(e)) {
        Get.snackbar(
            'We couldn\'t confirm your order',
            'The connection dropped. Tap Place order again to check. '
                'You won\'t be charged for it twice.',
            snackPosition: SnackPosition.BOTTOM,
            duration: const Duration(seconds: 6));
        return;
      }
      // A deal can run out between the price and the order: nothing was
      // placed, so show the new total.
      if (e.fieldError('promo_code') != null) {
        cart.removePromo();
        cart.promoError.value = e.message;
      }
      Get.snackbar('Order failed', e.message,
          snackPosition: SnackPosition.BOTTOM);
    } catch (e) {
      Get.snackbar('Order failed', 'Please try again.',
          snackPosition: SnackPosition.BOTTOM);
    } finally {
      isPlacingOrder.value = false;
    }
  }

  /// POST /orders' body. Also what the one-time key belongs to, so it holds
  /// only what the customer chose.
  Map<String, dynamic> _orderBody() {
    final user = SessionService.to.user.value;
    final name = user?.name.trim() ?? '';
    final phone = user?.phone.trim() ?? '';
    final notes = cart.orderNote.trim();
    return {
      'restaurant': cart.restaurant.value!.id,
      'type': 'delivery',
      'payment_method': 'cash', // only cash is accepted for now
      'items': cart.orderItemsPayload,
      'address': [deliveryAddress.value, deliveryCity.value]
          .where((p) => p.isNotEmpty)
          .join(', '),
      'latitude': lat.value,
      'longitude': lng.value,
      if (cart.promoCode.value.isNotEmpty) 'promo_code': cart.promoCode.value,
      if (notes.isNotEmpty) 'notes': notes,
      if (name.isNotEmpty) 'customer_name': name,
      if (phone.isNotEmpty) 'customer_phone': phone,
    };
  }

  /// Sends the order, and once more with the same key if no answer came.
  Future<Map<String, dynamic>> _send(Map<String, dynamic> body) async {
    final attempt = cart.attempt;
    final key = attempt.keyFor(body);
    for (var retry = false;; retry = true) {
      try {
        return await _repo.placeOrder(body, idempotencyKey: key);
      } on ApiException catch (e) {
        if (!_noAnswer(e)) {
          // 401 and 429 don't say whether an earlier try got through.
          if (e.statusCode != 401 && e.statusCode != 429) attempt.finish();
          rethrow;
        }
        attempt.markUnconfirmed();
        if (retry) rethrow;
        await Future.delayed(const Duration(seconds: 2));
      }
    }
  }

  /// No usable answer: a dropped connection, a timeout or a server error.
  /// The order may or may not exist.
  static bool _noAnswer(ApiException e) =>
      e.statusCode == 0 || (e.statusCode ?? 0) >= 500;

  @override
  void onClose() {
    instructionsController.dispose();
    promoController.dispose();
    super.onClose();
  }
}
