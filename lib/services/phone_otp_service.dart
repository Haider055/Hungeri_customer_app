import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'ApiService.dart';

/// Texts a code to a phone with Firebase, and turns the code into the
/// Firebase ID token that POST /auth/phone/verify and PUT /auth/me/phone
/// take.
///
/// Only used while the server asks for codes (`otp_required` in the answer to
/// POST /auth/phone/otp-claim). Firebase needs "Phone" switched on as a
/// sign-in method, and this app's signing fingerprints for Android.
class PhoneOtpService {
  @visibleForTesting
  PhoneOtpService();
  static PhoneOtpService instance = PhoneOtpService();

  FirebaseAuth get _auth => FirebaseAuth.instance;

  String? _phone;
  String? _verificationId;
  int? _resendToken;

  /// Texts [phone], which is exactly what otp-claim answered.
  ///
  /// Android can confirm a number on its own. If it does so at once, no code
  /// is needed and this answers the ID token; if it reads the SMS later,
  /// [onConfirmed] gets the token instead.
  Future<String?> sendCode(
    String phone, {
    required void Function(String idToken) onConfirmed,
  }) async {
    final result = Completer<String?>();
    if (phone != _phone) _resendToken = null;
    _phone = phone;
    _verificationId = null;

    await _auth.verifyPhoneNumber(
      phoneNumber: phone,
      forceResendingToken: _resendToken,
      verificationCompleted: (credential) async {
        try {
          final token = await _tokenFor(credential);
          if (!result.isCompleted) {
            result.complete(token);
          } else if (phone == _phone) {
            onConfirmed(token);
          }
        } catch (e) {
          // The customer can still type the code.
          debugPrint('[Otp] automatic check failed: $e');
          if (!result.isCompleted) result.completeError(_explain(e));
        }
      },
      verificationFailed: (e) {
        debugPrint('[Otp] sending failed: ${e.code} ${e.message}');
        if (!result.isCompleted) result.completeError(_explain(e));
      },
      codeSent: (id, resendToken) {
        _verificationId = id;
        _resendToken = resendToken;
        if (!result.isCompleted) result.complete(null);
      },
      codeAutoRetrievalTimeout: (id) => _verificationId = id,
    );
    return result.future.timeout(const Duration(seconds: 90),
        onTimeout: () => throw ApiException(
            'The code could not be sent. Please try again.',
            statusCode: 0));
  }

  /// Checks the typed [code].
  Future<String> idTokenFor(String code) async {
    final id = _verificationId;
    if (id == null) {
      throw ApiException('Ask for a new code, then enter it here.');
    }
    try {
      return await _tokenFor(
          PhoneAuthProvider.credential(verificationId: id, smsCode: code));
    } catch (e) {
      throw _explain(e);
    }
  }

  Future<String> _tokenFor(PhoneAuthCredential credential) async {
    final signedIn = await _auth.signInWithCredential(credential);
    final token = await signedIn.user?.getIdToken();
    // Only the token matters: Hungeri keeps its own sign-in.
    await _auth.signOut();
    if (token == null) throw ApiException('Please try the code again.');
    return token;
  }

  static ApiException _explain(Object e) {
    if (e is ApiException) return e;
    final code = e is FirebaseAuthException ? e.code : '';
    return ApiException(switch (code) {
      'invalid-verification-code' =>
        'That code isn\'t right. Check it and try again.',
      'session-expired' ||
      'code-expired' =>
        'That code has expired. Ask for a new one.',
      'invalid-phone-number' => 'Enter a valid mobile number.',
      'too-many-requests' =>
        'Too many tries from this phone. Please try again later.',
      'network-request-failed' =>
        'No internet connection. Please check your network.',
      _ => 'We couldn\'t check your number. Please try again.',
    });
  }
}
