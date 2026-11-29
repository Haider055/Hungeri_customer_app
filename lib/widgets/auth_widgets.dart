import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../Others/MyColors.dart';
import 'hungeri_logo.dart';

/// Shared building blocks for the sign-in screens, in the style of the
/// original login screen.
const Color kAuthOrange = Color(MyColors.orange);
const Color kAuthDark = Color(0xFF1A1A1A);

/// Page frame: back button (or an action on the right) with the logo in
/// the middle, title, subtitle and a scrollable body.
class AuthPage extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> children;
  final bool showBack;
  final Widget? trailing;
  final bool showLogo;

  const AuthPage({
    super.key,
    required this.title,
    this.subtitle,
    required this.children,
    this.showBack = true,
    this.trailing,
    this.showLogo = true,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 24.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 16.h),
              SizedBox(
                height: 44.h,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (showLogo) HungeriLogo(height: 30.h),
                    Row(
                      children: [
                        if (showBack)
                          Container(
                            width: 44.w,
                            height: 44.h,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF5F5F5),
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                            child: IconButton(
                              icon: const Icon(Icons.arrow_back,
                                  color: Colors.black, size: 20),
                              onPressed: Get.back,
                              padding: EdgeInsets.zero,
                            ),
                          ),
                        const Spacer(),
                        if (trailing != null) trailing!,
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(height: 28.h),
              Text(
                title,
                style: TextStyle(
                  fontSize: 30.sp,
                  fontWeight: FontWeight.w800,
                  color: Colors.black,
                  letterSpacing: -0.5,
                ),
              ),
              if (subtitle != null) ...[
                SizedBox(height: 6.h),
                Text(
                  subtitle!,
                  style: TextStyle(
                      fontSize: 15.sp,
                      color: Colors.grey.shade500,
                      height: 1.4),
                ),
              ],
              SizedBox(height: 32.h),
              ...children,
              SizedBox(height: 24.h),
            ],
          ),
        ),
      ),
    );
  }
}

InputDecoration _decoration(
    {String? hint, Widget? prefix, Widget? suffix, String? errorText}) {
  OutlineInputBorder border(Color c) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: BorderSide(color: c, width: 1.5),
      );
  return InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 15.sp),
    filled: true,
    fillColor: Colors.white,
    counterText: '',
    contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
    prefixIcon: prefix,
    suffixIcon: suffix,
    errorText: errorText,
    errorMaxLines: 3,
    enabledBorder: border(Colors.grey.shade300),
    focusedBorder: border(kAuthOrange),
    border: border(Colors.grey.shade300),
    errorBorder: border(Colors.red.shade300),
    focusedErrorBorder: border(Colors.red.shade400),
  );
}

/// Label + text field.
class AuthField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String? hint;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final Widget? prefix;
  final int? maxLength;
  final List<TextInputFormatter>? inputFormatters;
  final Iterable<String>? autofillHints;
  final TextCapitalization textCapitalization;
  final bool autofocus;

  /// Shown under the field, e.g. the server's errors[field][0].
  final String? errorText;
  final bool readOnly;
  final VoidCallback? onTap;
  final Widget? suffix;

  const AuthField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.keyboardType,
    this.textInputAction,
    this.onSubmitted,
    this.onChanged,
    this.prefix,
    this.maxLength,
    this.inputFormatters,
    this.autofillHints,
    this.textCapitalization = TextCapitalization.none,
    this.autofocus = false,
    this.errorText,
    this.readOnly = false,
    this.onTap,
    this.suffix,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 18.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AuthLabel(label),
          TextField(
            controller: controller,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            onSubmitted: onSubmitted,
            onChanged: onChanged,
            maxLength: maxLength,
            inputFormatters: inputFormatters,
            autofillHints: autofillHints,
            textCapitalization: textCapitalization,
            autofocus: autofocus,
            readOnly: readOnly,
            onTap: onTap,
            style: TextStyle(fontSize: 15.sp, color: Colors.black),
            decoration: _decoration(
                hint: hint,
                prefix: prefix,
                suffix: suffix,
                errorText: errorText),
          ),
        ],
      ),
    );
  }
}

class AuthLabel extends StatelessWidget {
  final String text;
  const AuthLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8.h),
      child: Text(
        text,
        style: TextStyle(
            fontSize: 14.sp,
            fontWeight: FontWeight.w500,
            color: Colors.grey.shade600),
      ),
    );
  }
}

/// Red banner shown while [error] is non-empty.
class AuthErrorBanner extends StatelessWidget {
  final RxString error;
  const AuthErrorBanner(this.error, {super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (error.value.isEmpty) return const SizedBox.shrink();
      return Container(
        width: double.infinity,
        padding: EdgeInsets.all(12.r),
        margin: EdgeInsets.only(bottom: 14.h),
        decoration: BoxDecoration(
          color: Colors.red.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(color: Colors.red.withValues(alpha: 0.25)),
        ),
        child: Row(children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 16),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(error.value,
                style: TextStyle(color: Colors.red, fontSize: 13.sp)),
          ),
        ]),
      );
    });
  }
}

/// Full-width orange button with a spinner while [loading].
class AuthPrimaryButton extends StatelessWidget {
  final String label;
  final RxBool loading;
  final VoidCallback onPressed;

  const AuthPrimaryButton({
    super.key,
    required this.label,
    required this.loading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() => SizedBox(
          width: double.infinity,
          height: 54.h,
          child: ElevatedButton(
            onPressed: loading.value ? null : onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: kAuthOrange,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14.r)),
              disabledBackgroundColor: kAuthOrange.withValues(alpha: 0.6),
            ),
            child: loading.value
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2.5))
                : Text(label,
                    style: TextStyle(
                        fontSize: 16.sp, fontWeight: FontWeight.w600)),
          ),
        ));
  }
}

/// Full-width outlined button (secondary action).
class AuthSecondaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback onPressed;

  const AuthSecondaryButton({
    super.key,
    required this.label,
    this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 54.h,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: Colors.grey.shade300, width: 1.5),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14.r)),
          backgroundColor: Colors.white,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, color: kAuthDark, size: 20.sp),
              SizedBox(width: 10.w),
            ],
            Text(label,
                style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87)),
          ],
        ),
      ),
    );
  }
}

/// "Question? Action" line, e.g. "New here? Create account".
class AuthLinkText extends StatelessWidget {
  final String prompt;
  final String action;
  final VoidCallback onTap;

  const AuthLinkText({
    super.key,
    required this.prompt,
    required this.action,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GestureDetector(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 8.h),
          child: RichText(
            text: TextSpan(
              style: TextStyle(fontSize: 14.sp, color: Colors.grey.shade500),
              children: [
                TextSpan(text: '$prompt '),
                TextSpan(
                  text: action,
                  style: TextStyle(
                      color: kAuthOrange,
                      fontWeight: FontWeight.w600,
                      fontSize: 14.sp),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AuthOrDivider extends StatelessWidget {
  const AuthOrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 22.h),
      child: Row(children: [
        Expanded(child: Divider(color: Colors.grey.shade300)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 14.w),
          child: Text('OR',
              style: TextStyle(
                  fontSize: 13.sp,
                  color: Colors.grey.shade400,
                  fontWeight: FontWeight.w500)),
        ),
        Expanded(child: Divider(color: Colors.grey.shade300)),
      ]),
    );
  }
}
