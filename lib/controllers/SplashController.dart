import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../routes/app_routes.dart';
import 'OnboardingController.dart';

class SplashController extends GetxController
    with GetSingleTickerProviderStateMixin {
  late AnimationController animController;
  late Animation<double> fadeAnim;
  late Animation<double> scaleAnim;

  @override
  void onInit() {
    super.onInit();
    _initAnimations();
    _navigate();
  }

  void _initAnimations() {
    animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    fadeAnim = CurvedAnimation(
      parent: animController,
      curve: Curves.easeIn,
    );

    scaleAnim = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(
        parent: animController,
        curve: Curves.easeOutBack,
      ),
    );

    animController.forward();
  }

  Future<void> _navigate() async {
    final results = await Future.wait([
      Future.delayed(const Duration(milliseconds: 2200)),
      OnboardingController.isDone(),
    ]);
    if (!Get.isRegistered<SplashController>()) return;

    // First launch → onboarding. Afterwards straight to home, signed in or
    // not: browsing never needs an account.
    final onboarded = results[1] as bool;
    Get.offAllNamed(onboarded ? AppRoutes.home : AppRoutes.onboarding);
  }

  @override
  void onClose() {
    animController.dispose();
    super.onClose();
  }
}
