import 'package:get/get.dart';

import '../routes/app_routes.dart';
import 'OrdersController.dart';
import 'RestaurantSearchController.dart';

/// The bottom tabs of the main screen.
class MainController extends GetxController {
  static const int home = 0;
  static const int search = 1;
  static const int cart = 2;
  static const int orders = 3;
  static const int account = 4;

  final RxInt tabIndex = home.obs;

  void changeTab(int index) {
    final leaving = tabIndex.value;
    tabIndex.value = index;

    final searchCtrl = Get.isRegistered<RestaurantSearchController>()
        ? Get.find<RestaurantSearchController>()
        : null;
    if (leaving == search && index != search) {
      searchCtrl?.focusNode.unfocus();
    }
    // Opening Search puts the cursor in the field, ready to type.
    if (index == search && leaving != search) {
      searchCtrl?.focusNode.requestFocus();
    }

    // Orders tab always shows fresh data from the API.
    if (index == orders && Get.isRegistered<OrdersController>()) {
      Get.find<OrdersController>().fetchOrders();
    }
  }

  /// Switches to [index] from anywhere, closing screens opened on top of
  /// the main screen first.
  static void openTab(int index) {
    if (!Get.isRegistered<MainController>()) {
      Get.offAllNamed(AppRoutes.home);
      return;
    }
    if (Get.currentRoute != AppRoutes.home) {
      Get.until((route) => route.settings.name == AppRoutes.home);
    }
    Get.find<MainController>().changeTab(index);
  }
}
