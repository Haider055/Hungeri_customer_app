import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Custom page transitions used across the app.
/// Applied per-route in AppPages via the `transition` property.
///
/// Usage in GetPage:
///   GetPage(
///     name:       AppRoutes.home,
///     page:       () => const HomeScreen(),
///     transition: AppTransitions.slide,
///   )

class AppTransitions {
  AppTransitions._();

  /// Default for most forward navigations — slide from right (iOS-style).
  static const Transition slide = Transition.cupertino;

  /// Used for modal-style screens — slides up from bottom.
  static const Transition slideUp = Transition.downToUp;

  /// Used for auth screens — simple fade.
  static const Transition fade = Transition.fade;

  /// Used for full-screen overlays — no animation.
  static const Transition none = Transition.noTransition;

  /// Standard duration for all transitions.
  static const Duration duration = Duration(milliseconds: 280);

  /// Slow duration — used for important moments (order success).
  static const Duration durationSlow = Duration(milliseconds: 420);
}

/// Wraps a screen in a fade-in animation.
/// Used as the `customTransition` property for order success screen.
class FadeInTransition extends CustomTransition {
  @override
  Widget buildTransition(
    BuildContext context,
    Curve? curve,
    Alignment? alignment,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return FadeTransition(
      opacity: CurvedAnimation(
        parent: animation,
        curve:  curve ?? Curves.easeInOut,
      ),
      child: child,
    );
  }
}

/// Slides up from bottom — used for cart and checkout.
class SlideUpTransition extends CustomTransition {
  @override
  Widget buildTransition(
    BuildContext context,
    Curve? curve,
    Alignment? alignment,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, 1),
        end:   Offset.zero,
      ).animate(CurvedAnimation(
        parent: animation,
        curve:  curve ?? Curves.easeOutCubic,
      )),
      child: child,
    );
  }
}
