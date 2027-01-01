import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../controllers/ChangePhoneController.dart';
import '../widgets/auth_widgets.dart';

class ChangePhoneScreen extends GetView<ChangePhoneController> {
  const ChangePhoneScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final sentTo = controller.sentTo.value;
      if (sentTo.isEmpty) {
        return AuthPage(
          title: 'Change phone number',
          showLogo: false,
          subtitle: 'You sign in with this number, and riders call it.',
          children: [
            AuthField(
              key: const ValueKey('phone'),
              label: 'New mobile number',
              controller: controller.phoneCtrl,
              hint: '0300 1234567',
              autofocus: true,
              keyboardType: TextInputType.phone,
              maxLength: 16,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')),
              ],
              onSubmitted: (_) => controller.submit(),
            ),
            AuthErrorBanner(controller.error),
            AuthPrimaryButton(
                label: 'Continue',
                loading: controller.isLoading,
                onPressed: controller.submit),
          ],
        );
      }
      return AuthPage(
        title: 'Enter the code',
        showLogo: false,
        subtitle: 'We sent a 6-digit code to $sentTo.',
        children: [
          AuthField(
            key: const ValueKey('code'),
            label: 'Code',
            controller: controller.codeCtrl,
            autofocus: true,
            keyboardType: TextInputType.number,
            maxLength: 6,
            autofillHints: const [AutofillHints.oneTimeCode],
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (v) {
              if (v.length == 6) controller.verifyCode();
            },
          ),
          AuthErrorBanner(controller.error),
          AuthPrimaryButton(
              label: 'Save number',
              loading: controller.isLoading,
              onPressed: controller.verifyCode),
          SizedBox(height: 18.h),
          AuthLinkText(
              prompt: 'Wrong number, or no code?',
              action: 'Go back',
              onTap: controller.changeNumber),
        ],
      );
    });
  }
}
