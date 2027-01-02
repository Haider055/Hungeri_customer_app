import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../routes/app_routes.dart';
import '../Repositories/OrderRepository.dart';
import '../services/ApiService.dart';
import '../models/SavedAddress.dart';
import '../services/active_orders_service.dart';
import '../services/address_book.dart';
import '../services/session_service.dart';
import '../widgets/time_sheet.dart';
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

  final AddressBook book = AddressBook.to;

  /// Null until the customer has picked a location — no made-up default.
  SavedAddress? get place => book.current.value;
  bool get hasAddress {
    final p = place;
    return p != null &&
        p.addressLine.isNotEmpty &&
        (p.latitude != 0 || p.longitude != 0);
  }

  @override
  void onInit() {
    super.onInit();
    cart.attempt.open();
    _loadAddress();
  }

  Future<void> _loadAddress() async {
    await book.ready;
    if (!isClosed) _priceForAddress();
  }

  /// Re-price the cart for the chosen address (delivery fee, and whether
  /// the restaurant delivers there), or just refresh it if there's none.
  void _priceForAddress() {
    if (hasAddress) {
      cart.setDeliveryLocation(place!.latitude, place!.longitude);
    }
    cart.refreshQuote();
  }

  Future<void> changeAddress() async {
    await Get.toNamed(AppRoutes.locationPicker);
    _priceForAddress();
  }

  Future<void> changeTime() async {
    final choice = await showTimeSheet(
      restaurantId: cart.restaurant.value!.id,
      type: cart.orderType.value,
      lat: cart.isPickup ? null : place?.latitude,
      lng: cart.isPickup ? null : place?.longitude,
      selected: cart.scheduledFor.value,
    );
    if (choice != null) cart.setTime(choice.slot);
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
    if (!cart.isPickup && !hasAddress) {
      // Signing in just now may have brought a saved address along. Show it
      // before anything is ordered there.
      await book.load();
      if (hasAddress) {
        _priceForAddress();
        Get.snackbar('Check the delivery address',
            'We filled in your saved address. Tap Place order if it\'s right.',
            snackPosition: SnackPosition.BOTTOM);
        return;
      }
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
      if (e.fieldError('scheduled_for') != null) {
        cart.setTime(null);
        cart.scheduleError.value = e.message;
      }
      if (e.fieldError('address_id') != null) {
        // Deleted on another phone: the next try sends the place itself.
        await book.forgetCurrentId();
        book.load();
        Get.snackbar('Check the delivery address',
            'This saved address was removed. Check it and place the order '
                'again.',
            snackPosition: SnackPosition.BOTTOM);
        return;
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
    final to = cart.isPickup ? null : place!;
    final time = cart.scheduledFor.value;
    return {
      'restaurant': cart.restaurant.value!.id,
      'type': cart.orderType.value,
      'payment_method': 'cash', // only cash is accepted for now
      'items': cart.orderItemsPayload,
      // A saved address goes by id, so the server adds the flat number and
      // the directions for the rider itself.
      if (to?.id != null)
        'address_id': to!.id
      else if (to != null) ...{
        'address': to.forOrder,
        'latitude': to.latitude,
        'longitude': to.longitude,
      },
      if (cart.promoCode.value.isNotEmpty) 'promo_code': cart.promoCode.value,
      if (time != null) 'scheduled_for': time,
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
