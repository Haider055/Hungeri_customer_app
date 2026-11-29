import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Primary brand color — #FFB81C (Hungeri yellow, from the logo).
  // Use AppColors.primary everywhere instead of hard-coding the hex.
  static const Color primary = Color(0xFFFFB81C);
  static const Color primaryLight = Color(0xFFFFCD5C);
  static const Color primaryDeep = Color(0xFFE09E00);

  // Surfaces & borders
  static const Color surface = Color(0xFF171B22);
  static const Color border = Color(0xFFE2E8F0);

  // Text
  static const Color textPrimary = Color(0xFFF4F5F7);
  static const Color textMid = Color(0xFFB7BEC9);
  static const Color textMute = Color(0xFF747D8C);

  // Semantic
  static const Color success = Color(0xFF34C759);
  static const Color warning = Color(0xFFFF9500);
  static const Color error = Color(0xFFFF3B30);

  // Neutrals
  static const Color white = Color(0xFFFFFFFF);
  static const Color base = Color(0xFF1C1C1E);
  static const Color scaffold = Color(0xFFF2F2F7);
}
