import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../controllers/AuthController.dart';
import '../widgets/auth_widgets.dart';

/// The customer's email. On a phone that has passed an SMS check for the
/// account this signs straight in; otherwise it leads to phone sign-in.
class LoginScreen extends GetView<AuthController> {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AuthPage(
      title: "What's your email?",
      subtitle: "We'll check if you already have an account.",
      children: [
        AuthField(
          label: 'Email',
          controller: controller.emailCtrl,
          hint: 'you@email.com',
          maxLength: 255,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.email],
          prefix: Icon(Icons.mail_outline_rounded,
              color: Colors.grey.shade500, size: 20.sp),
          onSubmitted: (_) => controller.continueWithEmail(),
        ),
        AuthErrorBanner(controller.error),
        AuthPrimaryButton(
          label: 'Continue',
          loading: controller.isLoading,
          onPressed: controller.continueWithEmail,
        ),
        SizedBox(height: 18.h),
        AuthLinkText(
          prompt: 'No email?',
          action: 'Use your phone number',
          onTap: controller.usePhoneInstead,
        ),
      ],
    );
  }
}
