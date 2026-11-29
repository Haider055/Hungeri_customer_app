import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../controllers/AuthController.dart';
import '../widgets/auth_widgets.dart';

/// Phone sign-in, step 1: the mobile number. Wording depends on why it's
/// showing (see [PhoneFlow]).
class PhoneScreen extends GetView<AuthController> {
  const PhoneScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final email = controller.checkedEmail;
    final hint = controller.phoneHint.value;
    // While the server's customer OTP is paused there's no SMS — the number
    // signs in on its own, so don't promise a code.
    final sms = controller.smsOn.value;
    final codeLine =
        sms ? "We'll text you a 6-digit code." : 'No code needed right now.';
    final (title, subtitle) = switch (controller.flow.value) {
      PhoneFlow.verifyPhone => (
          "Confirm it's you",
          'To sign in on this phone, enter the mobile number on your account'
              "${hint.isEmpty ? '' : ' (ending in $hint)'}. $codeLine"
        ),
      PhoneFlow.usePhone => (
          'Sign in with your phone number',
          'Enter your mobile number. $codeLine'
        ),
      PhoneFlow.newAccount => (
          'Create your account',
          '$email is new to Hungeri. Enter your mobile number. $codeLine'
        ),
      PhoneFlow.phoneOnly => (
          'Sign in with your phone',
          'Enter your mobile number. $codeLine'
        ),
    };

    return AuthPage(
      title: title,
      subtitle: subtitle,
      children: [
        AuthField(
          label: 'Mobile number',
          controller: controller.phoneCtrl,
          hint: hint.isEmpty ? '0300 1234567' : '03XX XXX$hint',
          autofocus: true,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.telephoneNumber],
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')),
          ],
          maxLength: 16,
          prefix: Icon(Icons.phone_iphone_rounded,
              color: Colors.grey.shade500, size: 20.sp),
          onSubmitted: (_) => controller.sendCode(),
        ),
        AuthErrorBanner(controller.error),
        AuthPrimaryButton(
          label: sms ? 'Send code' : 'Continue',
          loading: controller.isLoading,
          onPressed: controller.sendCode,
        ),
        SizedBox(height: 18.h),
        if (controller.flow.value == PhoneFlow.phoneOnly)
          AuthLinkText(
            prompt: 'Have an email?',
            action: 'Use it instead',
            onTap: Get.back,
          )
        else
          AuthLinkText(
            prompt: email.isEmpty ? 'Wrong email?' : 'Not $email?',
            action: 'Change it',
            onTap: controller.changeEmail,
          ),
      ],
    );
  }
}
