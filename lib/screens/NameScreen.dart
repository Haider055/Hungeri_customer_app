import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../controllers/AuthController.dart';
import '../widgets/auth_widgets.dart';

/// "What's your name?" — first screen after onboarding, where the customer
/// can also continue as a guest, and of the account section's Sign in
/// (with a back arrow instead). Inside the app it also shows after sign-in when
/// the account has no first name yet (profile_complete: false); there it
/// saves the name with PUT /auth/me and can't be skipped.
class NameScreen extends GetView<AuthController> {
  const NameScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final completing = controller.completingProfile.value;
    final guestAllowed = controller.guestAllowed && !completing;
    return PopScope(
      canPop: !completing,
      child: AuthPage(
        title: "What's your name?",
        subtitle: 'So the restaurant and rider know who the order is for.',
        showBack: !guestAllowed && !completing,
        children: [
          AuthField(
            label: 'First name',
            controller: controller.firstNameCtrl,
            hint: 'Ayesha',
            maxLength: 60,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.givenName],
          ),
          AuthField(
            label: 'Last name',
            controller: controller.lastNameCtrl,
            hint: 'Khan',
            maxLength: 60,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.familyName],
            onSubmitted: (_) => controller.continueWithName(),
          ),
          AuthErrorBanner(controller.error),
          AuthPrimaryButton(
            label: completing ? 'Save' : 'Continue',
            loading: controller.isLoading,
            onPressed: controller.continueWithName,
          ),
          if (!completing) ...[
            SizedBox(height: 16.h),
            AuthLinkText(
              prompt: 'Already have an account?',
              action: 'Log in',
              onTap: controller.goToSignIn,
            ),
          ],
          if (guestAllowed) ...[
            SizedBox(height: 10.h),
            AuthSecondaryButton(
              label: 'Continue as guest',
              onPressed: controller.continueAsGuest,
            ),
            SizedBox(height: 28.h),
            Text(
              'You can browse restaurants and menus without an account. '
              "You'll need one to place an order.",
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 12.5.sp, color: Colors.grey.shade500, height: 1.5),
            ),
          ],
        ],
      ),
    );
  }
}
