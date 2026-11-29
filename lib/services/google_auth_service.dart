import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

class GoogleAuthService {
  GoogleAuthService._();
  static final GoogleAuthService instance = GoogleAuthService._();

  final _firebaseAuth = FirebaseAuth.instance;
  bool _initialized = false;

  // ── Init — call once in main() ────────────────────────────
  Future<void> init() async {
    if (_initialized) return;
    await GoogleSignIn.instance.initialize();
    _initialized = true;
    debugPrint('[GoogleAuth] initialized');
  }

  // ── Sign In ───────────────────────────────────────────────
  Future<GoogleSignInResult?> signIn() async {
    try {
      await init();

      // v7.x requires supportsAuthenticate() check
      if (!GoogleSignIn.instance.supportsAuthenticate()) {
        throw Exception('Google Sign-In not supported on this platform');
      }

      // v7.x: shows the Google account picker
      final googleUser =
          await GoogleSignIn.instance.authenticate(); // user cancelled

      // Get idToken from Firebase (most reliable for backend verification)
      // First sign in to Firebase using the Google account
      // v7.x: use authorizationClient to get access token
      final scopes = ['email', 'profile', 'openid'];
      final auth =
          await googleUser.authorizationClient.authorizationForScopes(scopes);

      if (auth == null) {
        // Request authorization if not already granted
        await googleUser.authorizationClient.authorizeScopes(scopes);
        throw Exception('Please try signing in again');
      }

      // Sign into Firebase
      final credential = GoogleAuthProvider.credential(
        accessToken: auth.accessToken,
      );
      final userCredential =
          await _firebaseAuth.signInWithCredential(credential);

      final user = userCredential.user;
      if (user == null) throw Exception('Firebase user is null');

      // Get Firebase idToken — send this to Laravel backend
      final idToken = await user.getIdToken() ?? '';

      debugPrint('[GoogleAuth] signed in: ${user.email}');

      return GoogleSignInResult(
        uid: user.uid,
        name: googleUser.displayName ?? user.displayName ?? '',
        email: googleUser.email,
        photoUrl: user.photoURL,
        idToken: idToken,
        accessToken: auth.accessToken,
      );
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        debugPrint('[GoogleAuth] cancelled by user');
        return null; // user dismissed — not an error
      }
      debugPrint('[GoogleAuth] error ${e.code}: ${e.description}');
      rethrow;
    } catch (e) {
      debugPrint('[GoogleAuth] error: $e');
      rethrow;
    }
  }

  // ── Sign Out ──────────────────────────────────────────────
  Future<void> signOut() async {
    // v7.x: disconnect() fully resets state so account picker
    // shows again next time (not silently reusing last account)
    await GoogleSignIn.instance.disconnect();
    await _firebaseAuth.signOut();
    debugPrint('[GoogleAuth] signed out');
  }
}

// ── Result returned to AuthRepository ────────────────────────────────────────
class GoogleSignInResult {
  final String uid;
  final String name;
  final String email;
  final String? photoUrl;
  final String idToken; // Firebase ID token — send to Laravel
  final String accessToken;

  const GoogleSignInResult({
    required this.uid,
    required this.name,
    required this.email,
    this.photoUrl,
    required this.idToken,
    required this.accessToken,
  });
}
