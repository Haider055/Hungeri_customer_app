import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../controllers/AuthController.dart';
import '../widgets/auth_widgets.dart';

/// Second step of phone sign-in: the 6-digit SMS code. Submits by itself
/// once six digits are in.
class OtpScreen extends GetView<AuthController> {
  const OtpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AuthPage(
      title: 'Enter the code',
      subtitle: 'We sent a 6-digit code to ${controller.phone.value}.'
          '${controller.acceptsAnyCode ? '\nTesting: SMS is off, any 6 digits work.' : ''}',
      children: [
        TextField(
          controller: controller.codeCtrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          maxLength: 6,
          autofillHints: const [AutofillHints.oneTimeCode],
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: (v) {
            if (v.length == 6) controller.verifyCode();
          },
          style: TextStyle(
              fontSize: 28.sp,
              fontWeight: FontWeight.w700,
              letterSpacing: 14,
              color: Colors.black),
          decoration: InputDecoration(
            hintText: '••••••',
            hintStyle: TextStyle(
                color: Colors.grey.shade300,
                fontSize: 28.sp,
                letterSpacing: 14),
            counterText: '',
            contentPadding: EdgeInsets.symmetric(vertical: 18.h),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.r),
              borderSide: BorderSide(color: Colors.grey.shade300, width: 1.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.r),
              borderSide: const BorderSide(color: kAuthOrange, width: 1.5),
            ),
          ),
        ),
        SizedBox(height: 18.h),
        AuthErrorBanner(controller.error),
        AuthPrimaryButton(
          label: 'Verify',
          loading: controller.isLoading,
          onPressed: controller.verifyCode,
        ),
        SizedBox(height: 18.h),
        Obx(() {
          final wait = controller.resendIn.value;
          if (wait > 0) {
            return Center(
              child: Text(
                'Resend code in 0:${wait.toString().padLeft(2, '0')}',
                style: TextStyle(fontSize: 14.sp, color: Colors.grey.shade500),
              ),
            );
          }
          return AuthLinkText(
            prompt: "Didn't get it?",
            action: 'Resend code',
            onTap: () => controller.sendCode(resend: true),
          );
        }),
        AuthLinkText(
          prompt: 'Wrong number?',
          action: 'Change it',
          onTap: Get.back,
        ),
      ],
    );
  }
}
