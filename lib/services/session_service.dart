import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../Repositories/AuthRepository.dart';
import '../models/UserModel.dart';
import '../routes/app_routes.dart';
import '../utils/app_constants.dart';
import 'ApiService.dart';
import 'active_orders_service.dart';
import 'fcm_service.dart';
import 'realtime_service.dart';

/// Single source of truth for who is signed in.
///
/// The token lives in secure storage (ApiService); the user is cached in
/// SharedPreferences so the profile shows instantly on launch, then
/// refreshed from GET /auth/me. Guests have no token and can browse
/// everything — [ensureSignedIn] asks them to sign in only when an action
/// needs an account (placing an order, order history, profile).
class SessionService extends GetxService {
  static SessionService get to => Get.find<SessionService>();

  static const String _userKey = 'session_user';

  final _api = ApiService.instance;
  final _repo = AuthRepository();

  final Rxn<UserModel> user = Rxn<UserModel>();
  final RxBool isLoggedIn = false.obs;

  /// Call once before runApp (via Get.putAsync).
  Future<SessionService> init() async {
    // A token the server rejects (expired, signed out elsewhere) ends the
    // session locally.
    ApiService.onUnauthorized = () => signOut(callServer: false);

    // Tokens from the old dummy sign-in mean nothing to the server.
    final token = await _api.getToken();
    if (token != null && token.startsWith(AppConstants.mockTokenPrefix)) {
      await signOut(callServer: false);
    }

    if (await _api.hasToken()) {
      isLoggedIn.value = true;
      await _loadCachedUser();
      refreshUser(); // background — don't hold up the splash
      FcmService.instance.register(); // background
    }
    return this;
  }

  // ── Sign in / out ─────────────────────────────────────────

  Future<void> signIn(AuthResult result) async {
    await _api.setToken(result.token);
    isLoggedIn.value = true;
    await _setUser(result.user);
    FcmService.instance.register(); // background — never blocks sign-in
    if (Get.isRegistered<ActiveOrdersService>()) {
      ActiveOrdersService.to.refresh();
    }
  }

  /// Ends the session on this phone. [keepDevice] keeps the phone trusted
  /// so the next email sign-in needs no SMS code — only when the customer
  /// chose "remember this phone". The device id itself is never cleared.
  Future<void> signOut({bool callServer = true, bool keepDevice = false}) async {
    if (callServer && isLoggedIn.value) {
      // Stop pushes to this phone while the token still works.
      await FcmService.instance.unregister();
      try {
        await _repo.logout(keepDevice: keepDevice);
      } catch (e) {
        debugPrint('[Session] logout call failed: $e');
      }
    }
    // Private order channels belong to this customer — close them.
    await RealtimeService.instance.disconnect();
    await _api.clearToken();
    isLoggedIn.value = false;
    user.value = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userKey);
    if (Get.isRegistered<ActiveOrdersService>()) {
      await ActiveOrdersService.to.clear();
    }
  }

  /// Signs out every phone on the account. Throws if the server didn't.
  Future<void> signOutEverywhere() async {
    await FcmService.instance.unregister();
    try {
      await _repo.logoutEverywhere();
    } catch (_) {
      FcmService.instance.register(); // still signed in here
      rethrow;
    }
    await signOut(callServer: false);
  }

  /// Re-reads the account from GET /auth/me.
  Future<void> refreshUser() async {
    if (!isLoggedIn.value) return;
    try {
      await _setUser(await _repo.me());
    } on UnauthorizedException {
      // onUnauthorized has already cleared the session.
    } catch (e) {
      debugPrint('[Session] /auth/me failed, keeping cached user: $e');
    }
  }

  Future<void> updateUser(UserModel u) => _setUser(u);

  /// True when signed in; otherwise opens the sign-in flow and answers
  /// whether the customer signed in before coming back.
  Future<bool> ensureSignedIn() async {
    if (isLoggedIn.value) return true;
    await Get.toNamed(AppRoutes.login);
    return isLoggedIn.value;
  }

  // ── Cache ─────────────────────────────────────────────────

  Future<void> _setUser(UserModel u) async {
    user.value = u;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(u.raw));
  }

  Future<void> _loadCachedUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final s = prefs.getString(_userKey);
      if (s == null) return;
      user.value =
          UserModel.fromJson((jsonDecode(s) as Map).cast<String, dynamic>());
    } catch (e) {
      debugPrint('[Session] could not read cached user: $e');
    }
  }
}
