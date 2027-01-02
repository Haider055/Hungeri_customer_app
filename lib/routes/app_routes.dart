class AppRoutes {
  AppRoutes._();

  static const String splash = '/';
  static const String onboarding = '/onboarding';

  // ── Sign-in flow ──────────────────────────────────────────
  static const String name = '/name'; // first after onboarding
  static const String login = '/login'; // email — first inside the app
  static const String phone = '/phone'; // new email → SMS
  static const String otp = '/otp';

  /// Every screen of the sign-in flow — finishing it pops back past all of
  /// them to wherever it was opened from.
  static const List<String> auth = [
    name,
    login,
    phone,
    otp,
  ];

  static const String home = '/home';
  static const String restaurant = '/restaurant';
  static const String cart = '/cart';
  static const String checkout = '/checkout';
  static const String orderSuccess = '/order-success';
  static const String orders = '/orders';
  static const String orderDetail = '/order-detail';
  static const String profile = '/profile';
  static const String editProfile = '/edit-profile';
  static const String accountSettings = '/account-settings';
  static const String changePhone = '/change-phone';
  static const String addresses = '/addresses';
  static const String addAddress = '/add-address';
  static const String notifications = '/notifications';
  static const String locationPicker = '/location-picker';
}
