import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'AuthController.dart';
import '../models/UserModel.dart';
import '../routes/app_routes.dart';
import '../services/session_service.dart';

class ProfileController extends GetxController {
  final SessionService session = SessionService.to;

  /// The signed-in account, or null for a guest.
  Rxn<UserModel> get user => session.user;
  RxBool get isLoggedIn => session.isLoggedIn;

  /// Same start as a first-time customer: name first, with "Already have an
  /// account? Log in" going straight to the email screen.
  Future<void> signIn() async {
    if (session.isLoggedIn.value) return;
    await Get.toNamed(AppRoutes.name, arguments: AuthController.fromAccount);
  }

  void editProfile() => Get.toNamed(AppRoutes.editProfile);

  Future<void> logout() async {
    // "Remember this phone" keeps it trusted, so signing in again with the
    // email needs no SMS code. Off unless the customer ticks it.
    var keepDevice = false;
    final confirmed = await Get.dialog<bool>(
      StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Log out'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Are you sure you want to log out?'),
              const SizedBox(height: 8),
              CheckboxListTile(
                value: keepDevice,
                onChanged: (v) => setState(() => keepDevice = v ?? false),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text('Remember this phone'),
                subtitle: const Text(
                    'Sign in again with just your email, no SMS code.'),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Get.back(result: false),
                child: const Text('Cancel')),
            TextButton(
              onPressed: () => Get.back(result: true),
              child:
                  const Text('Log out', style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true) return;

    // Ends this device's session only — saved location, onboarding and the
    // cart stay, and the customer keeps browsing as a guest.
    await session.signOut(keepDevice: keepDevice);
    Get.snackbar('Logged out', 'You can keep browsing as a guest.',
        snackPosition: SnackPosition.BOTTOM);
  }
}
