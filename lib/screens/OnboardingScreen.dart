import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:lottie/lottie.dart';

import '../controllers/OnboardingController.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/hungeri_logo.dart';

class OnboardingScreen extends GetView<OnboardingController> {
  const OnboardingScreen({super.key});

  static const List<_Slide> _slides = [
    _Slide(
      lottie: 'assets/lottie/shopping.json',
      title: 'Hungry? Look around',
      body: 'Browse every restaurant and menu near you. '
          'No account needed to explore.',
    ),
    _Slide(
      icon: Icons.delivery_dining_rounded,
      title: 'Delivered to your door',
      body: 'Order in a few taps and pay cash when your food arrives.',
    ),
    _Slide(
      lottie: 'assets/lottie/order_success.json',
      title: 'Track every order',
      body: 'Follow each order from the kitchen to your door, '
          'with updates at every step.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // ── Top bar: logo, and Skip on the intro slides ──
            SizedBox(
              height: 52.h,
              child: Obx(() => Row(
                    children: [
                      SizedBox(width: 20.w),
                      HungeriLogo(height: 28.h),
                      const Spacer(),
                      if (controller.page.value <
                          OnboardingController.introCount)
                        TextButton(
                          onPressed: controller.skipIntro,
                          child: Text('Skip',
                              style: TextStyle(
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey.shade600)),
                        ),
                      SizedBox(width: 12.w),
                    ],
                  )),
            ),
            Expanded(
              child: PageView(
                controller: controller.pageController,
                onPageChanged: controller.onPageChanged,
                children: [
                  for (final s in _slides) _SlidePage(slide: s),
                  _LocationPage(controller: controller),
                ],
              ),
            ),
            // ── Dots ──
            Obx(() => Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(OnboardingController.pageCount, (i) {
                    final active = i == controller.page.value;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: EdgeInsets.symmetric(horizontal: 3.w),
                      width: active ? 22.w : 7.w,
                      height: 7.h,
                      decoration: BoxDecoration(
                        color: active ? kAuthOrange : Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(4.r),
                      ),
                    );
                  }),
                )),
            SizedBox(height: 18.h),
            // ── Next button on the intro slides ──
            Obx(() => controller.page.value < OnboardingController.introCount
                ? Padding(
                    padding: EdgeInsets.fromLTRB(24.w, 0, 24.w, 20.h),
                    child: SizedBox(
                      width: double.infinity,
                      height: 54.h,
                      child: ElevatedButton(
                        onPressed: controller.next,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kAuthOrange,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14.r)),
                        ),
                        child: Text(
                          controller.page.value ==
                                  OnboardingController.introCount - 1
                              ? 'Get started'
                              : 'Next',
                          style: TextStyle(
                              fontSize: 16.sp, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  )
                : SizedBox(height: 20.h)),
          ],
        ),
      ),
    );
  }
}

class _Slide {
  final String? lottie;
  final IconData? icon;
  final String title;
  final String body;
  const _Slide(
      {this.lottie, this.icon, required this.title, required this.body});
}

/// Picture + title + body, used by every page.
class _PageLayout extends StatelessWidget {
  final Widget art;
  final String title;
  final String body;
  final List<Widget> actions;

  const _PageLayout({
    required this.art,
    required this.title,
    required this.body,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 28.w),
      child: Column(
        children: [
          Expanded(child: Center(child: art)),
          Text(title,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 26.sp,
                  fontWeight: FontWeight.w800,
                  color: kAuthDark,
                  letterSpacing: -0.4)),
          SizedBox(height: 10.h),
          Text(body,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 15.sp, color: Colors.grey.shade600, height: 1.45)),
          SizedBox(height: 24.h),
          ...actions,
          SizedBox(height: 12.h),
        ],
      ),
    );
  }
}

Widget _iconArt(IconData icon) => Container(
      width: 180.w,
      height: 180.w,
      decoration: BoxDecoration(
        color: kAuthOrange.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 88.sp, color: kAuthOrange),
    );

class _SlidePage extends StatelessWidget {
  final _Slide slide;
  const _SlidePage({required this.slide});

  @override
  Widget build(BuildContext context) {
    return _PageLayout(
      art: slide.lottie != null
          ? Lottie.asset(slide.lottie!,
              width: 260.w,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) =>
                  _iconArt(Icons.restaurant_menu_rounded))
          : _iconArt(slide.icon ?? Icons.restaurant_menu_rounded),
      title: slide.title,
      body: slide.body,
    );
  }
}

class _LocationPage extends StatelessWidget {
  final OnboardingController controller;
  const _LocationPage({required this.controller});

  @override
  Widget build(BuildContext context) {
    return _PageLayout(
      art: _iconArt(Icons.location_on_rounded),
      title: 'Where should we deliver?',
      body: 'Your location shows the restaurants that deliver to you. '
          'We currently deliver within Sargodha.',
      actions: [
        SizedBox(
          width: double.infinity,
          height: 54.h,
          child: ElevatedButton.icon(
            onPressed: controller.setLocation,
            icon: const Icon(Icons.my_location_rounded),
            label: Text('Set delivery location',
                style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w600)),
            style: ElevatedButton.styleFrom(
              backgroundColor: kAuthOrange,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14.r)),
            ),
          ),
        ),
        TextButton(
          onPressed: controller.next,
          child: Text('Not now',
              style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade600)),
        ),
      ],
    );
  }
}
