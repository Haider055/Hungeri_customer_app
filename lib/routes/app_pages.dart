import 'package:devstine_customer/bindings/MyBindings.dart';
import 'package:devstine_customer/routes/app_routes.dart';
import 'package:devstine_customer/routes/middleware/app_transitions.dart';
import 'package:devstine_customer/controllers/AccountSettingsController.dart';
import 'package:devstine_customer/controllers/ChangePhoneController.dart';
import 'package:devstine_customer/screens/AccountSettingsScreen.dart';
import 'package:devstine_customer/screens/AddressesScreen.dart';
import 'package:devstine_customer/screens/ChangePhoneScreen.dart';
import 'package:devstine_customer/screens/CartScreen.dart';
import 'package:devstine_customer/screens/CheckoutScreen.dart';
import 'package:devstine_customer/screens/EditProfileScreen.dart';
import 'package:devstine_customer/screens/LocationPickerScreen.dart';
import 'package:devstine_customer/screens/LoginScreen.dart';
import 'package:devstine_customer/screens/MainScreen.dart';
import 'package:devstine_customer/screens/NameScreen.dart';
import 'package:devstine_customer/screens/NotificationsScreen.dart';
import 'package:devstine_customer/screens/OnboardingScreen.dart';
import 'package:devstine_customer/screens/OrderDetailScreen.dart';
import 'package:devstine_customer/screens/OrderSuccessScreen.dart';
import 'package:devstine_customer/screens/OrdersScreen.dart';
import 'package:devstine_customer/screens/OtpScreen.dart';
import 'package:devstine_customer/screens/PhoneScreen.dart';
import 'package:devstine_customer/screens/ProfileScreen.dart';
import 'package:devstine_customer/screens/RestaurantDetailScreen.dart';
import 'package:devstine_customer/screens/splash_screen.dart';
import 'package:get/get.dart';

class AppPages {
  AppPages._();

  static final List<GetPage> pages = [
    GetPage(
        name: AppRoutes.splash,
        page: () => const SplashScreen(),
        transition: AppTransitions.fade,
        binding: SplashBinding()),
    GetPage(
      name: AppRoutes.onboarding,
      page: () => const OnboardingScreen(),
      binding: OnboardingBinding(),
      transition: AppTransitions.fade,
    ),

    // ── Sign-in flow (all screens share one AuthController) ──
    GetPage(
      name: AppRoutes.name,
      page: () => const NameScreen(),
      binding: LoginBinding(guestAllowed: true),
      transition: AppTransitions.slide,
    ),
    GetPage(
      name: AppRoutes.login,
      page: () => const LoginScreen(),
      binding: LoginBinding(),
      transition: AppTransitions.slide,
    ),
    GetPage(
      name: AppRoutes.otp,
      page: () => const OtpScreen(),
      transition: AppTransitions.slide,
    ),
    GetPage(
      name: AppRoutes.phone,
      page: () => const PhoneScreen(),
      transition: AppTransitions.slide,
    ),
    GetPage(
      name: AppRoutes.home,
      page: () => const MainScreen(),
      binding: MainBinding(),
      transition: AppTransitions.fade,
    ),
    GetPage(
      name: AppRoutes.locationPicker,
      page: () => const LocationPickerScreen(),
      binding: LocationBinding(),
      transition: AppTransitions.slideUp,
    ),
    GetPage(
      name: AppRoutes.restaurant,
      page: () => const RestaurantDetailScreen(),
      binding: RestaurantDetailBinding(),
      transition: AppTransitions.slide,
    ),
    GetPage(
      name: AppRoutes.cart,
      page: () => const CartScreen(),
      transition: AppTransitions.slideUp,
    ),
    GetPage(
      name: AppRoutes.checkout,
      page: () => const CheckoutScreen(),
      binding: CheckoutBinding(),
      transition: AppTransitions.slideUp,
    ),
    GetPage(
      name: AppRoutes.orderSuccess,
      page: () => const OrderSuccessScreen(),
      customTransition: FadeInTransition(),
      transitionDuration: AppTransitions.durationSlow,
    ),
    GetPage(
      name: AppRoutes.orders,
      page: () => const OrdersScreen(),
      binding: OrdersBinding(),
      transition: AppTransitions.slide,
    ),
    GetPage(
      name: AppRoutes.orderDetail,
      page: () => const OrderDetailScreen(),
      binding: OrderDetailBinding(),
      transition: AppTransitions.slide,
    ),
    GetPage(
      name: AppRoutes.profile,
      page: () => const ProfileScreen(),
      binding: ProfileBinding(),
      transition: AppTransitions.fade,
    ),
    GetPage(
      name: AppRoutes.editProfile,
      page: () => const EditProfileScreen(),
      binding: EditProfileBinding(),
      transition: AppTransitions.slide,
    ),
    GetPage(
      name: AppRoutes.accountSettings,
      page: () => const AccountSettingsScreen(),
      binding: BindingsBuilder.put(() => AccountSettingsController()),
      transition: AppTransitions.slide,
    ),
    GetPage(
      name: AppRoutes.changePhone,
      page: () => const ChangePhoneScreen(),
      binding: BindingsBuilder.put(() => ChangePhoneController()),
      transition: AppTransitions.slide,
    ),
    GetPage(
      name: AppRoutes.addresses,
      page: () => const AddressesScreen(),
      binding: AddressesBinding(),
      transition: AppTransitions.slide,
    ),
    GetPage(
      name: AppRoutes.addAddress,
      page: () => const LocationPickerScreen(),
      binding: LocationBinding(),
      transition: AppTransitions.slideUp,
    ),
    GetPage(
      name: AppRoutes.notifications,
      page: () => const NotificationsScreen(),
      binding: NotificationsBinding(),
      transition: AppTransitions.slide,
    ),
  ];
}
