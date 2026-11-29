import 'dart:io';
import 'dart:math';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../utils/app_constants.dart';

/// Who this phone is, for sign-in.
///
/// [id] is made once — 32 random bytes as 64 lowercase hex characters —
/// and kept in secure storage (Android Keystore / iOS Keychain). It is sent
/// on POST /auth/email/login and /auth/phone/verify so a phone that passed
/// an SMS check can sign in by email alone. It is never regenerated on
/// sign-out; only an app reinstall loses it.
class DeviceIdentity {
  DeviceIdentity._();

  static const _storage = FlutterSecureStorage();
  static final _validId = RegExp(r'^[0-9a-f]{64}$');

  static String? _id;
  static String? _name;

  static Future<String> id() async {
    if (_id != null) return _id!;
    final saved = await _storage.read(key: AppConstants.deviceIdKey);
    if (saved != null && _validId.hasMatch(saved)) return _id = saved;

    final rnd = Random.secure();
    final made = List.generate(
        32, (_) => rnd.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
    await _storage.write(key: AppConstants.deviceIdKey, value: made);
    return _id = made;
  }

  /// A readable name for the phone, e.g. "samsung SM-A546E" or
  /// "iPhone 15 Pro". Shown to the customer in their list of devices.
  static Future<String> name() async {
    if (_name != null) return _name!;
    String n = 'Phone';
    try {
      final info = DeviceInfoPlugin();
      if (kIsWeb) {
        n = 'Web browser';
      } else if (Platform.isAndroid) {
        final a = await info.androidInfo;
        n = '${a.manufacturer} ${a.model}'.trim();
      } else if (Platform.isIOS) {
        final i = await info.iosInfo;
        n = i.modelName.isNotEmpty ? i.modelName : i.model;
      }
    } catch (e) {
      debugPrint('[DeviceIdentity] device name failed: $e');
    }
    return _name = n.isEmpty ? 'Phone' : n;
  }
}
