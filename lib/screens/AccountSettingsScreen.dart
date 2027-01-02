import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../controllers/AccountSettingsController.dart';

class AccountSettingsScreen extends GetView<AccountSettingsController> {
  const AccountSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final red = Colors.red.shade400;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text('Account settings',
            style: TextStyle(fontSize: 17.sp, fontWeight: FontWeight.w700)),
      ),
      body: Obx(() {
        final busy = controller.isBusy.value;
        final phone = controller.session.user.value?.phone ?? '';
        return ListView(
          children: [
            if (busy) const LinearProgressIndicator(),
            ListTile(
              leading: const Icon(Icons.phone_iphone_rounded),
              title: const Text('Phone number'),
              subtitle: Text(phone.isEmpty ? 'Add your number' : phone),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: busy ? null : controller.changePhone,
            ),
            ListTile(
              leading: const Icon(Icons.devices_rounded),
              title: const Text('Sign out everywhere'),
              subtitle: const Text('Signs out every phone on your account'),
              onTap: busy ? null : controller.signOutEverywhere,
            ),
            ListTile(
              leading: Icon(Icons.delete_outline_rounded, color: red),
              title: Text('Delete account', style: TextStyle(color: red)),
              subtitle: const Text('Closes your account for good'),
              onTap: busy ? null : controller.deleteAccount,
            ),
            if (controller.version.value.isNotEmpty)
              Padding(
                padding: EdgeInsets.all(16.r),
                child: Text('Version ${controller.version.value}',
                    style: TextStyle(
                        fontSize: 12.sp, color: Colors.grey.shade500)),
              ),
          ],
        );
      }),
    );
  }
}
