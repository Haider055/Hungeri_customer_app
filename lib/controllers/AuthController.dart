import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../Others/Commons.dart';
import '../Repositories/AuthRepository.dart';
import '../routes/app_routes.dart';
import '../services/ApiService.dart';
import '../services/phone_otp_service.dart';
import '../services/session_service.dart';

/// Why the phone step is showing — decides its wording and whether the
/// email goes with the sign-in.
enum PhoneFlow {
  /// Email is registered but this phone isn't trusted: confirm the
  /// account's number (ends in [AuthController.phoneHint]).
  verifyPhone,

  /// Old account with no verified number: plain phone sign-in.
  usePhone,

  /// No account uses the email: phone sign-up, then the email is saved.
  newAccount,

  /// The customer chose to sign in with their phone instead of an email.
  phoneOnly,
}

/// Drives every sign-in screen. Customers have no password:
///  1. email → POST /auth/email/login;
///  2. a trusted phone is signed straight in; otherwise the answer says to
///     verify by phone: number → POST /auth/phone/otp-claim → SMS code →
///     POST /auth/phone/verify, which also trusts this phone for 60 days;
///  3. a new account gets its email (and name, if not given yet) saved
///     with PUT /auth/me.
///
/// The flow starts at the name after onboarding (guest allowed) and from
/// the account section's Sign in (no guest option); checkout and orders
/// start at the email. Registered by the binding of whichever screen opens
/// first; the others share this controller.
class AuthController extends GetxController {
  AuthController({this.guestAllowed = false});

  /// Route argument for the name screen opened from the account section:
  /// the customer is already browsing as a guest, so there's no
  /// "Continue as guest", just Back.
  static const String fromAccount = 'from_account';

  /// Opened right after onboarding, where the customer can still choose to
  /// continue as a guest.
  final bool guestAllowed;

  final _repo = AuthRepository();
  final _otp = PhoneOtpService.instance;
  SessionService get _session => SessionService.to;

  final RxBool isLoading = false.obs;
  final RxString error = ''.obs;

  @override
  void onInit() {
    super.onInit();
    // Learn the server's OTP state early so the phone screen reads right.
    _repo.otpEnabled().then((on) => smsOn.value = on);
  }

  // ── Name ──────────────────────────────────────────────────
  final firstNameCtrl = TextEditingController();
  final lastNameCtrl = TextEditingController();

  /// Signed in, but the account has no first name yet — the name screen
  /// saves it and finishes the flow.
  final RxBool completingProfile = false.obs;

  // ── Email ─────────────────────────────────────────────────
  final emailCtrl = TextEditingController();

  /// The email POST /auth/email/login was last asked about.
  String? _checkedEmail;

  // ── Phone ─────────────────────────────────────────────────
  final phoneCtrl = TextEditingController();
  final codeCtrl = TextEditingController();

  final Rx<PhoneFlow> flow = PhoneFlow.phoneOnly.obs;

  /// Whether the server sends an SMS code (customer OTP on). While it's off
  /// the phone screen skips straight to signing in. Checked once up front
  /// so the screen's wording is right; [sendCode] re-checks before acting.
  final RxBool smsOn = false.obs;

  /// Last 4 digits of the account's number (verifyPhone only).
  final RxString phoneHint = ''.obs;

  /// Number the code was sent to, as the server gave it: +923001234567.
  final RxString phone = ''.obs;
  final RxInt resendIn = 0.obs;
  Timer? _resendTimer;
  static const int _resendSeconds = 30;

  String get _firstName => firstNameCtrl.text.trim();
  String get _lastName => lastNameCtrl.text.trim();
  String get _email => emailCtrl.text.trim().toLowerCase();

  /// The email the phone step is for, for display.
  String get checkedEmail => _checkedEmail ?? '';

  bool get acceptsAnyCode => _otp.acceptsAnyCode;

  /// Clears the shared error when a screen opens.
  void resetError() => error.value = '';

  void _open(String route) {
    error.value = '';
    Get.toNamed(route)?.then((_) => error.value = '');
  }

  // ═══ Name ═════════════════════════════════════════════════

  Future<void> continueWithName() async {
    if (_firstName.isEmpty) {
      error.value = 'Enter your first name.';
      return;
    }
    if (!completingProfile.value) {
      _open(AppRoutes.login);
      return;
    }
    await _run(() async {
      await _session.updateUser(await _repo.updateMe(
        firstName: _firstName,
        lastName: _lastName,
      ));
      completingProfile.value = false;
      _done(welcomeBack: false);
    });
  }

  /// "Already have an account? Log in" — skip the name step and go straight
  /// to the email screen.
  void goToSignIn() => _open(AppRoutes.login);

  // ═══ Email ════════════════════════════════════════════════

  Future<void> continueWithEmail() async {
    final email = _email;
    if (!Commons.isValidEmail(email)) {
      error.value = 'Enter a valid email address.';
      return;
    }
    await _run(() async {
      final res = await _repo.emailLogin(email);
      _checkedEmail = email;
      phoneHint.value = res.phoneHint ?? '';
      switch (res.status) {
        case EmailLoginStatus.signedIn:
          await _afterSignIn(res.auth!);
        case EmailLoginStatus.verifyPhone:
          _openPhone(PhoneFlow.verifyPhone);
        case EmailLoginStatus.usePhone:
          _openPhone(PhoneFlow.usePhone);
        case EmailLoginStatus.newAccount:
          _openPhone(PhoneFlow.newAccount);
        case EmailLoginStatus.password:
          error.value = 'This account signs in on the partner or rider app.';
      }
    });
  }

  /// "Use your phone number instead" on the email screen.
  void usePhoneInstead() {
    _checkedEmail = null;
    phoneHint.value = '';
    _openPhone(PhoneFlow.phoneOnly);
  }

  /// "Wrong email?" — back to the email screen.
  void changeEmail() =>
      Get.until((route) => route.settings.name == AppRoutes.login);

  void _openPhone(PhoneFlow f) {
    flow.value = f;
    phoneCtrl.clear();
    _open(AppRoutes.phone);
  }

  /// A Pakistani mobile number as +923XXXXXXXXX, or null if it isn't one.
  /// Accepts 03001234567, 3001234567, +923001234567 and spaced forms.
  static String? _normalizePk(String raw) {
    final match = RegExp(r'^(?:\+?92|0)?(3\d{9})$')
        .firstMatch(raw.replaceAll(RegExp(r'[\s-]'), ''));
    return match == null ? null : '+92${match.group(1)}';
  }

  // ═══ Phone ════════════════════════════════════════════════

  /// Asks the server for a code, then sends it. Opens the code screen
  /// unless [resend] is true (already on it). While the server's customer
  /// OTP is paused, there's no SMS: this signs straight in with the number.
  Future<void> sendCode({bool resend = false}) async {
    final raw = phoneCtrl.text.trim();
    if (raw.isEmpty) {
      error.value = 'Enter your mobile number, like 0300 1234567.';
      return;
    }
    final hint = phoneHint.value;
    if (flow.value == PhoneFlow.verifyPhone &&
        hint.isNotEmpty &&
        !raw.replaceAll(RegExp(r'\D'), '').endsWith(hint)) {
      error.value = "That isn't the number on this account. "
          'Enter the one ending in $hint.';
      return;
    }
    await _run(() async {
      // OTP paused on the server → no Firebase, no code screen: verify the
      // number straight away.
      if (!await _repo.otpEnabled()) {
        final number = _normalizePk(raw);
        if (number == null) {
          error.value = 'Enter a valid mobile number, like 0300 1234567.';
          return;
        }
        phone.value = number;
        final result = await _repo.verifyPhone(
          phone: number,
          email: flow.value == PhoneFlow.verifyPhone ? _checkedEmail : null,
        );
        _resendTimer?.cancel();
        await _afterSignIn(result);
        return;
      }
      try {
        phone.value = await _repo.otpClaim(raw);
      } on ApiException catch (e) {
        throw switch (e.reason) {
          'phone_limit' => ApiException(
              'This number has had its 5 codes for today. '
              'Please try again tomorrow.',
              statusCode: 429),
          'daily_limit' => ApiException(
              "We can't send any more codes today. Please try again tomorrow.",
              statusCode: 429),
          _ => e,
        };
      }
      await _otp.sendCode(phone.value);
      codeCtrl.clear();
      _startResendTimer();
      if (resend) {
        Get.snackbar('Code sent', 'We sent a new code to ${phone.value}.',
            snackPosition: SnackPosition.BOTTOM);
      } else if (Get.currentRoute != AppRoutes.otp) {
        _open(AppRoutes.otp);
      }
    });
  }

  // ═══ Code ═════════════════════════════════════════════════

  Future<void> verifyCode() async {
    final code = codeCtrl.text.trim();
    if (code.length != 6) {
      error.value = 'Enter the 6-digit code.';
      return;
    }
    await _run(() async {
      final token = await _otp.idTokenFor(phone: phone.value, code: code);
      final result = await _repo.verifyPhone(
        firebaseIdToken: token,
        // Only a verify_phone answer ties the code to that email's account.
        email: flow.value == PhoneFlow.verifyPhone ? _checkedEmail : null,
      );
      _resendTimer?.cancel();
      await _afterSignIn(result);
    });
  }

  void _startResendTimer() {
    _resendTimer?.cancel();
    resendIn.value = _resendSeconds;
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (resendIn.value <= 1) {
        resendIn.value = 0;
        t.cancel();
      } else {
        resendIn.value--;
      }
    });
  }

  // ═══ After sign-in ════════════════════════════════════════

  /// Saves the session, then whatever the account is missing: the email
  /// typed for a new account, and the first name.
  Future<void> _afterSignIn(AuthResult result) async {
    await _session.signIn(result);
    var user = result.user;

    // A new email belongs on the account the phone opened. An existing
    // account that already has another email keeps it.
    final email = _checkedEmail;
    if (flow.value == PhoneFlow.newAccount &&
        email != null &&
        (result.isNewUser || user.email.isEmpty)) {
      try {
        user = await _repo.updateMe(email: email);
        await _session.updateUser(user);
      } on ApiException catch (e) {
        Get.snackbar("Couldn't save your email", e.message,
            snackPosition: SnackPosition.BOTTOM);
      }
    }

    if (result.profileComplete || user.firstName.isNotEmpty) {
      _done(welcomeBack: !result.isNewUser);
      return;
    }

    // No first name on the account yet. Use the one from onboarding if
    // there is one; otherwise ask.
    completingProfile.value = true;
    if (_firstName.isNotEmpty) {
      try {
        await _session.updateUser(await _repo.updateMe(
          firstName: _firstName,
          lastName: _lastName,
        ));
        completingProfile.value = false;
        _done(welcomeBack: !result.isNewUser);
        return;
      } on ApiException catch (e) {
        debugPrint('[Auth] saving onboarding name failed: $e');
      }
    }
    _open(AppRoutes.name);
  }

  // ═══ Helpers ══════════════════════════════════════════════

  Future<void> _run(Future<void> Function() body) async {
    if (isLoading.value) return;
    isLoading.value = true;
    error.value = '';
    try {
      await body();
    } on ApiException catch (e) {
      error.value = e.message;
    } catch (e) {
      debugPrint('[Auth] $e');
      error.value = 'Something went wrong. Please try again.';
    } finally {
      isLoading.value = false;
    }
  }

  /// Leaves the sign-in flow and returns to wherever it was opened from
  /// (checkout, orders, profile, onboarding → home).
  void _done({required bool welcomeBack}) {
    final name = _session.user.value?.firstName ?? '';
    final who = name.isEmpty ? '' : ', $name';
    Get.until((route) => !AppRoutes.auth.contains(route.settings.name));
    Get.snackbar(
      welcomeBack ? 'Welcome back$who' : 'Welcome to Hungeri$who',
      'You are signed in.',
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(seconds: 2),
    );
  }

  /// Home is underneath; they'll sign in when they place an order.
  void continueAsGuest() => Get.back();

  @override
  void onClose() {
    _resendTimer?.cancel();
    for (final c in [
      phoneCtrl,
      codeCtrl,
      firstNameCtrl,
      lastNameCtrl,
      emailCtrl,
    ]) {
      c.dispose();
    }
    super.onClose();
  }
}
