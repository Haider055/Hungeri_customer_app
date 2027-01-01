import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:devstine_customer/models/UserModel.dart';
import 'package:devstine_customer/services/ApiService.dart';
import 'package:devstine_customer/services/device_identity.dart';
import 'package:devstine_customer/services/fcm_service.dart';

/// What every sign-in call answers with.
class AuthResult {
  final String token;
  final UserModel user;
  final bool isNewUser;
  final bool profileComplete;

  const AuthResult({
    required this.token,
    required this.user,
    required this.isNewUser,
    required this.profileComplete,
  });

  factory AuthResult.fromData(Map<String, dynamic> data) {
    final user =
        UserModel.fromJson((data['user'] as Map).cast<String, dynamic>());
    return AuthResult(
      token: data['token']?.toString() ?? '',
      user: user,
      isNewUser: data['is_new_user'] == true,
      profileComplete: data['profile_complete'] is bool
          ? data['profile_complete'] as bool
          : user.profileComplete,
    );
  }

  factory AuthResult.fromResponse(dynamic res) =>
      AuthResult.fromData((res['data'] as Map).cast<String, dynamic>());
}

/// What POST /auth/email/login says comes next.
enum EmailLoginStatus {
  /// This phone is trusted for the account — [EmailLoginResult.auth] is set.
  signedIn,

  /// Registered, but this phone isn't trusted: phone sign-in with this email.
  verifyPhone,

  /// Old account with no verified number: phone sign-in without the email.
  usePhone,

  /// Staff, rider or restaurant account — not for this app.
  password,

  /// No account uses this email: phone sign-up, then save the email.
  newAccount,
}

class EmailLoginResult {
  final EmailLoginStatus status;

  /// Set when [status] is signedIn.
  final AuthResult? auth;

  /// Last 4 digits of the account's number, when [status] is verifyPhone.
  final String? phoneHint;

  const EmailLoginResult(this.status, {this.auth, this.phoneHint});
}

/// What POST /auth/phone/otp-claim answers.
class OtpClaim {
  /// The number in +92 form: what the code goes to, and what is verified.
  final String phone;

  /// False while the server has SMS codes paused: go on with [phone] alone.
  final bool codeNeeded;
  const OtpClaim({required this.phone, required this.codeNeeded});
}

/// The /auth endpoints of the customer API (v1). Customers have no
/// password: they sign in with their email on a trusted phone, or with
/// their phone number and an SMS code.
class AuthRepository {
  final _api = ApiService.instance;

  // ── Sign-in ───────────────────────────────────────────────

  /// POST /auth/email/login — always 200; data.status says what's next.
  Future<EmailLoginResult> emailLogin(String email) async {
    final fcm = FcmService.instance;
    final pushToken = await fcm.currentToken();
    final res = await _api.post(
      '/auth/email/login',
      {
        'email': email,
        'device_id': await DeviceIdentity.id(),
        'device_name': await DeviceIdentity.name(),
        'device_type': Platform.isAndroid ? "ANDROID" : "IOS",
        if (pushToken != null && pushToken.isNotEmpty) 'token': pushToken,
      },
      auth: false,
    );
    final data = (res['data'] as Map).cast<String, dynamic>();
    switch (data['status']) {
      case 'signed_in':
        return EmailLoginResult(EmailLoginStatus.signedIn,
            auth: AuthResult.fromData(data));
      case 'verify_phone':
        return EmailLoginResult(EmailLoginStatus.verifyPhone,
            phoneHint: data['phone_hint']?.toString());
      case 'use_phone':
        return const EmailLoginResult(EmailLoginStatus.usePhone);
      case 'password':
        return const EmailLoginResult(EmailLoginStatus.password);
      case 'new':
        return const EmailLoginResult(EmailLoginStatus.newAccount);
      default:
        throw ApiException('Something went wrong. Please try again.');
    }
  }

  /// GET /auth/otp — is customer OTP switched on for the server right now?
  /// While it's off, phone sign-in skips Firebase and the SMS code, and
  /// POST /auth/phone/verify is sent with the plain number instead of a
  /// firebase_id_token. Defaults to off (the server's current state) if the
  /// flag can't be read.
  Future<bool> otpEnabled() async {
    try {
      final res = await _api.get('/auth/otp', auth: false);
      final data = res is Map ? res['data'] : null;
      final value = (data is Map ? data['customer'] : null) ??
          (res is Map ? res['customer'] : null);
      return value == true;
    } catch (e) {
      if (kDebugMode) debugPrint('[Auth] GET /auth/otp failed: $e');
      return false;
    }
  }

  /// POST /auth/phone/otp-claim — asks permission before an SMS is sent, and
  /// says whether one is needed at all. Resend is this call again.
  Future<OtpClaim> otpClaim(String phone, {String country = 'PK'}) async {
    try {
      final res = await _api.post(
        '/auth/phone/otp-claim',
        {'phone': phone, 'phone_country': country},
        auth: false,
      );
      return OtpClaim(
        phone: res['data']['phone'].toString(),
        codeNeeded: res['data']['otp_required'] != false,
      );
    } on ApiException catch (e) {
      throw switch (e.reason) {
        'phone_limit' => ApiException(
            'This number has had all its codes for today. '
            'Please try again tomorrow.',
            statusCode: 429),
        'daily_limit' => ApiException(
            "We can't send any more codes today. Please try again tomorrow.",
            statusCode: 429),
        _ => e,
      };
    }
  }

  /// POST /auth/phone/verify — signs in (or opens the account).
  ///
  /// Two modes, matching the server's OTP switch ([otpEnabled]):
  ///  • OTP on:  pass [firebaseIdToken] — the Firebase ID token taken after
  ///    signing in with the SMS code (await currentUser.getIdToken()).
  ///  • OTP off: pass [phone] (the +92 number) and no token; the server
  ///    trusts it while customer OTP is paused.
  ///
  /// Send [email] only when sign-in started from a verify_phone answer.
  Future<AuthResult> verifyPhone({
    String? firebaseIdToken,
    String? phone,
    String? email,
    String locale = 'en',
  }) async {
    assert(firebaseIdToken != null || phone != null,
        'verifyPhone needs a firebaseIdToken (OTP on) or a phone (OTP off)');
    // Register push in the same call: when an FCM token is present we send it
    // with device_type, so no separate POST /devices is needed at sign-in.
    final pushToken = await FcmService.instance.currentToken();
    final dynamic res;
    try {
      res = await _api.post(
        '/auth/phone/verify',
        {
          if (firebaseIdToken != null)
            'firebase_id_token': firebaseIdToken
          else if (phone != null)
            'phone': phone,
          'device_id': await DeviceIdentity.id(),
          'device_name': await DeviceIdentity.name(),
          if (email != null && email.isNotEmpty) 'email': email,
          if (pushToken != null && pushToken.isNotEmpty) ...{
            'token': pushToken,
            'device_type': Platform.isAndroid ? 'ANDROID' : 'IOS',
          },
          'locale': locale,
        },
        auth: false,
      );
    } on ApiException catch (e) {
      if (kDebugMode) {
        debugPrint('[Auth] POST /auth/phone/verify failed: '
            '${e.statusCode} ${e.message}'
            '${e.errors.isEmpty ? '' : '\n${_pretty(e.errors)}'}');
      }
      rethrow;
    }
    // Debug builds only — the answer holds the sign-in token.
    if (kDebugMode) {
      debugPrint('[Auth] POST /auth/phone/verify response:\n${_pretty(res)}');
    }
    return AuthResult.fromResponse(res);
  }

  static String _pretty(Object? json) {
    try {
      return const JsonEncoder.withIndent('  ').convert(json);
    } catch (_) {
      return json.toString();
    }
  }

  // ── The signed-in account ─────────────────────────────────

  Future<UserModel> me() async {
    final res = await _api.get('/auth/me');
    return UserModel.fromJson((res['data'] as Map).cast<String, dynamic>());
  }

  /// PUT /auth/me — only the fields given change. For [email] and
  /// [dateOfBirth], null leaves it as is and '' clears it.
  Future<UserModel> updateMe({
    String? firstName,
    String? lastName,
    String? email,
    String? dateOfBirth,
    String? locale,
  }) async {
    final res = await _api.put('/auth/me', {
      if (firstName != null) 'first_name': firstName,
      if (lastName != null) 'last_name': lastName,
      if (email != null) 'email': email.isEmpty ? null : email,
      if (dateOfBirth != null)
        'date_of_birth': dateOfBirth.isEmpty ? null : dateOfBirth,
      if (locale != null) 'locale': locale,
    });
    return UserModel.fromJson((res['data'] as Map).cast<String, dynamic>());
  }

  /// PUT /auth/me/phone — with the ID token of an SMS code, or the plain
  /// number while the server has codes paused (see [otpClaim]).
  Future<UserModel> updatePhone({String? phone, String? firebaseIdToken}) =>
      _user(_api.put('/auth/me/phone', {
        if (firebaseIdToken != null)
          'firebase_id_token': firebaseIdToken
        else
          'phone': phone,
      }));

  Future<UserModel> uploadAvatar(String path) =>
      _user(_api.upload('/auth/me/avatar', 'avatar', path));

  Future<UserModel> removeAvatar() => _user(_api.delete('/auth/me/avatar'));

  static Future<UserModel> _user(Future<dynamic> call) async =>
      UserModel.fromJson(
          ((await call)['data'] as Map).cast<String, dynamic>());

  /// DELETE /auth/me — closes the account for good. Refused while an order
  /// is on its way.
  Future<void> deleteAccount() => _api.delete('/auth/me');

  /// POST /auth/logout-all — signs out and forgets every phone.
  Future<void> logoutEverywhere() => _api.post('/auth/logout-all', const {});

  /// POST /auth/logout — signs out this phone. [keepDevice] true keeps it
  /// trusted for email sign-in ("remember this phone"); otherwise the next
  /// sign-in needs an SMS code.
  Future<void> logout({bool keepDevice = false}) =>
      _api.post('/auth/logout', {'keep_device': keepDevice});
}
