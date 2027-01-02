import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../Repositories/AuthRepository.dart';
import '../routes/app_routes.dart';
import '../services/ApiService.dart';
import '../services/session_service.dart';

/// Account settings: phone number, other phones, closing the account.
class AccountSettingsController extends GetxController {
  final SessionService session = SessionService.to;
  final _repo = AuthRepository();

  final RxBool isBusy = false.obs;
  final RxString version = ''.obs;

  @override
  void onInit() {
    super.onInit();
    PackageInfo.fromPlatform()
        .then((p) => version.value = p.version)
        .catchError((_) => '');
  }

  void changePhone() => Get.toNamed(AppRoutes.changePhone);

  Future<void> signOutEverywhere() async {
    if (!await _confirm(
      'Sign out everywhere',
      'You will be signed out on every phone, including this one.',
      'Sign out',
    )) {
      return;
    }
    await _run(() async {
      await session.signOutEverywhere();
      _leave('Signed out everywhere', 'You can keep browsing as a guest.');
    });
  }

  Future<void> deleteAccount() async {
    if (!await _confirm(
      'Delete your account?',
      'Your account, saved addresses and favourites will be removed. '
          'This can\'t be undone.',
      'Delete account',
    )) {
      return;
    }
    await _run(() async {
      await _repo.deleteAccount();
      await session.signOut(callServer: false);
      _leave('Account deleted', 'Your Hungeri account has been closed.');
    });
  }

  Future<void> _run(Future<void> Function() body) async {
    if (isBusy.value) return;
    isBusy.value = true;
    try {
      await body();
    } on ApiException catch (e) {
      Get.snackbar('That didn\'t work', e.message,
          snackPosition: SnackPosition.BOTTOM,
          duration: const Duration(seconds: 5));
    } finally {
      isBusy.value = false;
    }
  }

  void _leave(String title, String message) {
    Get.until((route) => route.settings.name != AppRoutes.accountSettings);
    Get.snackbar(title, message, snackPosition: SnackPosition.BOTTOM);
  }

  Future<bool> _confirm(String title, String text, String action) async =>
      await Get.dialog<bool>(AlertDialog(
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(
              onPressed: () => Get.back(result: false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: Text(action, style: const TextStyle(color: Colors.red)),
          ),
        ],
      )) ==
      true;
}
