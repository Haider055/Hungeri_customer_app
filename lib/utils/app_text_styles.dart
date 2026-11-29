import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'app_colors.dart';

class AppText {
  static TextStyle h1 = TextStyle(
      fontSize: 24.sp, fontWeight: FontWeight.w700, color: AppColors.base);
  static TextStyle h2 = TextStyle(
      fontSize: 20.sp, fontWeight: FontWeight.w600, color: AppColors.base);
  static TextStyle h3 = TextStyle(
      fontSize: 17.sp, fontWeight: FontWeight.w600, color: AppColors.base);
  static TextStyle body = TextStyle(
      fontSize: 14.sp, fontWeight: FontWeight.w400, color: AppColors.base);
  static TextStyle bodyMid = TextStyle(
      fontSize: 14.sp, fontWeight: FontWeight.w500, color: AppColors.base);
  static TextStyle small = TextStyle(fontSize: 12.sp, color: AppColors.textMid);
  static TextStyle caption =
      TextStyle(fontSize: 11.sp, color: AppColors.textMute);
  static TextStyle price = TextStyle(
      fontSize: 15.sp, fontWeight: FontWeight.w700, color: AppColors.primary);
}
