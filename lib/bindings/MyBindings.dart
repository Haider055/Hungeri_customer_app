import '../models/OrderModel.dart';
import 'package:devstine_customer/controllers/AddressesController.dart';
import 'package:devstine_customer/controllers/CartController.dart';
import 'package:devstine_customer/controllers/CheckoutController.dart';
import 'package:devstine_customer/controllers/EditProfileController.dart';
import 'package:devstine_customer/controllers/HomeController.dart';
import 'package:devstine_customer/controllers/LocationController.dart';
import 'package:devstine_customer/controllers/AuthController.dart';
import 'package:devstine_customer/controllers/OnboardingController.dart';
import 'package:devstine_customer/controllers/MainController.dart';
import 'package:devstine_customer/controllers/NotificationsController.dart';
import 'package:devstine_customer/controllers/OrderDetailController.dart';
import 'package:devstine_customer/controllers/OrdersController.dart';
import 'package:devstine_customer/controllers/ProfileController.dart';
import 'package:devstine_customer/controllers/RestaurantDetailController.dart';
import 'package:devstine_customer/controllers/RestaurantSearchController.dart';
import 'package:devstine_customer/controllers/SplashController.dart';
import 'package:devstine_customer/models/RestaurantModel.dart';
import 'package:devstine_customer/services/active_orders_service.dart';
import 'package:devstine_customer/services/address_book.dart';
import 'package:devstine_customer/services/favourites_service.dart';
import 'package:devstine_customer/services/inbox_service.dart';
import 'package:get/get.dart';

/// Puts app-lifetime singletons — registered once when the app starts.
class InitialBinding implements Bindings {
  @override
  void dependencies() {
    Get.put<CartController>(CartController(), permanent: true);
    Get.put<ActiveOrdersService>(ActiveOrdersService(), permanent: true);
    Get.put<AddressBook>(AddressBook(), permanent: true);
    Get.put<InboxService>(InboxService(), permanent: true);
    Get.put<FavouritesService>(FavouritesService(), permanent: true);
  }
}

/// The whole sign-in flow shares one AuthController, created with the
/// first screen (name or email) and disposed when the flow is left. A later
/// screen in the flow keeps the one already there.
class LoginBinding implements Bindings {
  LoginBinding({this.guestAllowed = false});

  /// The name screen offers "Continue as guest", unless it was opened from
  /// the account section.
  final bool guestAllowed;

  @override
  void dependencies() {
    if (Get.isRegistered<AuthController>()) return;
    Get.put<AuthController>(AuthController(
      guestAllowed:
          guestAllowed && Get.arguments != AuthController.fromAccount,
    ));
  }
}

class OnboardingBinding implements Bindings {
  @override
  void dependencies() {
    Get.put<OnboardingController>(OnboardingController());
  }
}

class MainBinding implements Bindings {
  @override
  void dependencies() {
    Get.put<MainController>(MainController());
    Get.put<HomeController>(HomeController());
    Get.put<OrdersController>(OrdersController());
    Get.put<ProfileController>(ProfileController());
    Get.put<RestaurantSearchController>(RestaurantSearchController());
  }
}

class HomeBinding implements Bindings {
  @override
  void dependencies() {
    Get.put<HomeController>(HomeController());
  }
}

class SplashBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<SplashController>(() => SplashController());
  }
}

class LocationBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<LocationController>(() => LocationController());
  }
}

class RestaurantDetailBinding extends Bindings {
  @override
  void dependencies() {
    final args = Get.arguments;
    final restaurant = args is RestaurantModel ? args : null;
    final id = restaurant?.id ?? args?.toString() ?? '';
    Get.put<RestaurantDetailController>(
      RestaurantDetailController(id, initialRestaurant: restaurant),
    );
  }
}

class CheckoutBinding extends Bindings {
  @override
  void dependencies() {
    Get.put<CheckoutController>(CheckoutController());
  }
}

class OrdersBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<OrdersController>(() => OrdersController());
  }
}

class OrderDetailBinding extends Bindings {
  @override
  void dependencies() {
    final args = Get.arguments;
    final initial = args is OrderModel ? args : null;
    final id = initial?.id ?? args?.toString() ?? '';
    Get.put<OrderDetailController>(OrderDetailController(id, initial: initial));
  }
}

class ProfileBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ProfileController>(() => ProfileController());
  }
}

class EditProfileBinding extends Bindings {
  @override
  void dependencies() {
    Get.put<EditProfileController>(EditProfileController());
  }
}

class AddressesBinding extends Bindings {
  @override
  void dependencies() {
    Get.put<AddressesController>(AddressesController());
  }
}

class NotificationsBinding extends Bindings {
  @override
  void dependencies() {
    Get.put<NotificationsController>(NotificationsController());
  }
}
