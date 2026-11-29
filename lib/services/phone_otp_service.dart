/// Sends the SMS code and turns the code the customer types into the
/// Firebase ID token that POST /auth/phone/verify expects.
///
/// This is only used while the server's customer OTP is ON
/// (AuthRepository.otpEnabled). It's OFF now, so phone sign-in skips this
/// class entirely — the number is sent to /auth/phone/verify on its own.
///
/// TODO(firebase): when OTP comes back on, wire this to Firebase:
///  • [sendCode]:  FirebaseAuth.instance.verifyPhoneNumber(phoneNumber: ...)
///    and keep the verificationId.
///  • [idTokenFor]: sign in with
///    PhoneAuthProvider.credential(verificationId, smsCode: code), then
///    return `await FirebaseAuth.instance.currentUser!.getIdToken()`.
///    This is the ID token — NOT the verificationId and NOT the code.
///    Decode its middle part (jwt.io): `aud` must be "hungeri-e36ff" and it
///    must contain `phone_number`. A different `aud` means the app's
///    google-services.json / GoogleService-Info.plist is from the wrong
///    Firebase project.
class PhoneOtpService {
  PhoneOtpService._();
  static final PhoneOtpService instance = PhoneOtpService._();

  /// Firebase is off, so the screen says any code works.
  bool get acceptsAnyCode => true;

  /// [phone] is exactly what POST /auth/phone/otp-claim answered.
  Future<void> sendCode(String phone) async {}

  Future<String> idTokenFor({
    required String phone,
    required String code,
  }) async =>
      'fake:$phone';
}
