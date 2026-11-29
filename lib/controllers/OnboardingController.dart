import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../routes/app_routes.dart';

/// First-launch flow: three intro slides → delivery location → the name step
/// of sign-in. Shown once; [doneKey] remembers it.
class OnboardingController extends GetxController {
  static const String doneKey = 'onboarding_done';

  static const int introCount = 3;
  static const int locationPage = introCount; // 3
  static const int pageCount = introCount + 1;

  final pageController = PageController();
  final RxInt page = 0.obs;

  static Future<bool> isDone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(doneKey) ?? false;
  }

  void onPageChanged(int i) => page.value = i;

  /// The last page moves on to sign-in.
  void next() {
    if (page.value >= locationPage) {
      _startSignIn();
    } else {
      _goTo(page.value + 1);
    }
  }

  void skipIntro() => _goTo(locationPage);

  void _goTo(int i) {
    pageController.animateToPage(i,
        duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
  }

  /// Opens the map picker (it asks for location permission and starts at
  /// the customer's GPS position); the pick is saved as the delivery
  /// location the home screen and checkout read.
  Future<void> setLocation() async {
    final result = await Get.toNamed(AppRoutes.locationPicker);
    if (result is Map && (result['address']?.toString() ?? '').isNotEmpty) {
      next();
    }
  }

  Future<void> _markDone() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(doneKey, true);
  }

  /// Home goes underneath so finishing (or skipping) sign-in lands there.
  Future<void> _startSignIn() async {
    await _markDone();
    Get.offAllNamed(AppRoutes.home);
    Get.toNamed(AppRoutes.name);
  }

  @override
  void onClose() {
    pageController.dispose();
    super.onClose();
  }
}
