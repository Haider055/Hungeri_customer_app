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
  final TextEditingController instructionsController = TextEditingController();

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
    try {
      isPlacingOrder.value = true;

      // Queue limit: re-check with the server (falls back to the local list)
      // right before placing, so a just-finished order frees its slot.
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

      final user = SessionService.to.user.value;

      final address = [deliveryAddress.value, deliveryCity.value]
          .where((p) => p.isNotEmpty)
          .join(', ');

      final order = await _repo.placeOrder(
        restaurantId: cart.restaurant.value!.id,
        items: cart.orderItemsPayload,
        address: address,
        latitude: lat.value,
        longitude: lng.value,
        paymentMethod: 'cash', // only cash is accepted for now
        notes: instructionsController.text.trim(),
        customerName: user?.name.trim(),
        customerPhone: user?.phone.trim(),
      );

      // The confirmation screen shows the quote's delivery estimate; the
      // new order has no prep time until the restaurant accepts.
      final minutes = cart.quote.value?.delivery?['delivery_minutes'];
      if (minutes != null) order.putIfAbsent('delivery_minutes', () => minutes);

      await activeOrders.add(order);
      cart.clear();

      Get.offNamedUntil(
        AppRoutes.orderSuccess,
        ModalRoute.withName(AppRoutes.home),
        arguments: order,
      );
    } on ApiException catch (e) {
      Get.snackbar('Order failed', e.message,
          snackPosition: SnackPosition.BOTTOM);
    } catch (e) {
      Get.snackbar('Order failed', 'Please try again.',
          snackPosition: SnackPosition.BOTTOM);
    } finally {
      isPlacingOrder.value = false;
    }
  }

  @override
  void onClose() {
    instructionsController.dispose();
    super.onClose();
  }
}
