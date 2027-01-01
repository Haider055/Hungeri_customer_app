import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../controllers/EditProfileController.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/customer_avatar.dart';

class EditProfileScreen extends GetView<EditProfileController> {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final grey = Colors.grey.shade500;
    return AuthPage(
      title: 'Your details',
      showLogo: false,
      subtitle: 'Your phone number signs you in, so there is no password.',
      children: [
        Obx(() {
          final url = controller.avatarUrl;
          final saving = controller.isSavingPhoto.value;
          return Row(
            children: [
              CustomerAvatar(url: url, size: 64.w),
              TextButton(
                onPressed: saving ? null : controller.changePhoto,
                child: Text(saving
                    ? 'Saving...'
                    : url == null
                        ? 'Add a photo'
                        : 'Change photo'),
              ),
              if (url != null && !saving)
                TextButton(
                  onPressed: controller.removePhoto,
                  child: const Text('Remove'),
                ),
            ],
          );
        }),
        SizedBox(height: 14.h),
        Obx(() {
          final errs = controller.fieldErrors;
          return Column(
            children: [
              AuthField(
                label: 'First name',
                controller: controller.firstNameCtrl,
                maxLength: 60,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.givenName],
                errorText: errs['first_name'],
              ),
              AuthField(
                label: 'Last name (optional)',
                controller: controller.lastNameCtrl,
                maxLength: 60,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.familyName],
                errorText: errs['last_name'],
              ),
              AuthField(
                label: 'Email',
                controller: controller.emailCtrl,
                hint: 'you@email.com',
                maxLength: 255,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.email],
                prefix: Icon(Icons.mail_outline_rounded,
                    color: grey, size: 20.sp),
                errorText: errs['email'],
              ),
              AuthField(
                label: 'Date of birth (optional)',
                controller: controller.dobCtrl,
                hint: 'Choose a date',
                readOnly: true,
                onTap: () => controller.pickDob(context),
                prefix:
                    Icon(Icons.cake_outlined, color: grey, size: 20.sp),
                suffix: controller.dateOfBirth.value == null
                    ? null
                    : IconButton(
                        tooltip: 'Clear',
                        icon: Icon(Icons.close_rounded,
                            color: grey, size: 20.sp),
                        onPressed: controller.clearDob,
                      ),
                errorText: errs['date_of_birth'],
              ),
            ],
          );
        }),
        AuthErrorBanner(controller.error),
        AuthPrimaryButton(
          label: 'Save',
          loading: controller.isSaving,
          onPressed: controller.save,
        ),
      ],
    );
  }
}
