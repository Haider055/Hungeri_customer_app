import 'package:devstine_customer/controllers/SplashController.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../widgets/hungeri_logo.dart';

class SplashScreen extends GetView<SplashController> {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // White, like the native launch screen, so there's no flash.
      backgroundColor: Colors.white,
      body: Center(
        child: AnimatedBuilder(
          animation: controller.animController,
          builder: (_, __) => FadeTransition(
            opacity: controller.fadeAnim,
            child: ScaleTransition(
              scale: controller.scaleAnim,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  HungeriLogo(height: 72.h),
                  SizedBox(height: 14.h),
                  Text(
                    'Food at your door',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 14.sp,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
