import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../Repositories/AuthRepository.dart';
import '../services/ApiService.dart';
import '../services/phone_otp_service.dart';
import '../services/session_service.dart';

/// Changes the account's number with PUT /auth/me/phone. The new number is
/// confirmed with an SMS code whenever the server asks for one.
class ChangePhoneController extends GetxController {
  final _repo = AuthRepository();
  final _otp = PhoneOtpService.instance;

  final phoneCtrl = TextEditingController();
  final codeCtrl = TextEditingController();

  /// The number a code was sent to; empty until then.
  final RxString sentTo = ''.obs;
  final RxBool isLoading = false.obs;
  final RxString error = ''.obs;

  Future<void> submit() => _run(() async {
        final raw = phoneCtrl.text.trim();
        if (raw.isEmpty) {
          error.value = 'Enter your new mobile number.';
          return;
        }
        final claim = await _repo.otpClaim(raw);
        if (!claim.codeNeeded) {
          await _save(phone: claim.phone);
          return;
        }
        final token = await _otp.sendCode(claim.phone,
            onConfirmed: (t) => _run(() => _save(idToken: t)));
        if (token != null) {
          await _save(idToken: token);
          return;
        }
        codeCtrl.clear();
        sentTo.value = claim.phone;
      });

  Future<void> verifyCode() => _run(() async {
        final code = codeCtrl.text.trim();
        if (code.length != 6) {
          error.value = 'Enter the 6-digit code.';
          return;
        }
        await _save(idToken: await _otp.idTokenFor(code));
      });

  void changeNumber() {
    sentTo.value = '';
    error.value = '';
  }

  Future<void> _save({String? phone, String? idToken}) async {
    final user =
        await _repo.updatePhone(phone: phone, firebaseIdToken: idToken);
    await SessionService.to.updateUser(user);
    if (isClosed) return;
    Get.back();
    Get.snackbar('Number changed', 'Your number is now ${user.phone}.',
        snackPosition: SnackPosition.BOTTOM);
  }

  Future<void> _run(Future<void> Function() body) async {
    if (isLoading.value || isClosed) return;
    isLoading.value = true;
    error.value = '';
    try {
      await body();
    } on ApiException catch (e) {
      error.value = e.message;
    } catch (e) {
      debugPrint('[ChangePhone] $e');
      error.value = 'Something went wrong. Please try again.';
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    phoneCtrl.dispose();
    codeCtrl.dispose();
    super.onClose();
  }
}
