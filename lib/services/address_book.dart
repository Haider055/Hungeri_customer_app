import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../Repositories/AddressRepository.dart';
import '../models/SavedAddress.dart';
import 'ApiService.dart';
import 'session_service.dart';

/// The customer's addresses, and the one they are ordering to.
///
/// Signed in, the list lives on the server (/addresses) and follows the
/// customer to any phone. A guest's list stays on this phone, and moves to
/// the account when they sign in.
class AddressBook extends GetxService {
  static AddressBook get to => Get.find<AddressBook>();

  static const String _guestKey = 'guest_addresses';
  static const String _oldKey = 'saved_addresses';

  final _repo = AddressRepository();
  final RxList<SavedAddress> addresses = <SavedAddress>[].obs;
  final RxBool isLoading = false.obs;
  final RxString error = ''.obs;

  /// Where the next order goes, or null until one is picked. [SavedAddress.id]
  /// is set when it is one of the account's addresses.
  final Rxn<SavedAddress> current = Rxn<SavedAddress>();

  bool get _signedIn => SessionService.to.isLoggedIn.value;
  Worker? _session;
  Future<void>? _loading;
  late final Future<void> ready;

  @override
  void onInit() {
    super.onInit();
    ready = _start();
    _session = ever(SessionService.to.isLoggedIn, (_) => _onSession());
  }

  Future<void> _start() async {
    await _loadCurrent();
    await load();
  }

  Future<void> _onSession() async {
    addresses.clear();
    // The id belonged to the account that just signed out.
    final c = current.value;
    if (!_signedIn && c?.id != null) await choose(_withoutId(c!));
    await load();
  }

  // ── The list ──────────────────────────────────────────────

  /// Loads the list. Never throws: [error] says what went wrong.
  Future<void> load() => _loading ??= _load().whenComplete(() {
        _loading = null;
      });

  Future<void> _load() async {
    isLoading.value = true;
    bool signedIn;
    do {
      signedIn = _signedIn;
      await _loadOnce(signedIn);
    } while (signedIn != _signedIn); // signed in or out meanwhile
    isLoading.value = false;
  }

  Future<void> _loadOnce(bool signedIn) async {
    error.value = '';
    try {
      if (signedIn) await _moveGuestAddresses();
      final list = signedIn ? await _repo.list() : await _guestAddresses();
      if (signedIn != _signedIn) return;
      addresses.value = list;
      await _matchCurrent();
    } on ApiException catch (e) {
      error.value = e.message;
    } catch (e) {
      debugPrint('[Addresses] load failed: $e');
      error.value = 'Could not load your addresses. Please try again.';
    }
  }

  /// Keeps [current] in step with the list: an edited address is refreshed,
  /// a deleted one keeps its place but loses its id, and with nothing picked
  /// yet the default is used.
  Future<void> _matchCurrent() async {
    final c = current.value;
    if (c == null) {
      final d = addresses.firstWhereOrNull((a) => a.isDefault);
      if (d != null) await choose(d);
      return;
    }
    if (c.id == null) {
      // The same place as one on the account: order to that one.
      final same = addresses.firstWhereOrNull((a) =>
          a.id != null &&
          a.addressLine == c.addressLine &&
          (a.latitude - c.latitude).abs() < 0.0001 &&
          (a.longitude - c.longitude).abs() < 0.0001);
      if (same != null) await choose(same);
      return;
    }
    await choose(
        addresses.firstWhereOrNull((a) => a.id == c.id) ?? _withoutId(c));
  }

  /// Adds [a], or saves it over the one with the same id. Throws an
  /// [ApiException] the form can show.
  Future<SavedAddress> save(SavedAddress a, {SavedAddress? replacing}) async {
    late final SavedAddress saved;
    if (_signedIn) {
      saved = a.id == null ? await _repo.create(a) : await _repo.update(a);
      await _reload();
    } else {
      final list = addresses.toList();
      final i = replacing == null ? -1 : list.indexOf(replacing);
      saved = a.copyWith(isDefault: a.isDefault || list.isEmpty);
      i >= 0 ? list[i] = saved : list.add(saved);
      await _setGuestList(list, defaultOne: saved.isDefault ? saved : null);
      if (replacing != null && identical(current.value, replacing)) {
        await choose(saved);
      }
    }
    return saved;
  }

  Future<void> setDefault(SavedAddress a) async {
    if (_signedIn) {
      await _repo.setDefault(a.id!);
      await _reload();
    } else {
      await _setGuestList(addresses.toList(), defaultOne: a);
    }
  }

  Future<void> remove(SavedAddress a) async {
    if (_signedIn) {
      try {
        await _repo.delete(a.id!);
      } on ApiException catch (e) {
        if (e.statusCode != 404) rethrow; // already gone
      }
      await _reload();
    } else {
      final list = addresses.toList()..remove(a);
      await _setGuestList(list,
          defaultOne: a.isDefault && list.isNotEmpty ? list.first : null);
    }
  }

  /// A change must show in the list even if a load was already on its way.
  Future<void> _reload() async {
    await _loading;
    await load();
  }

  // ── Guests ────────────────────────────────────────────────

  Future<List<SavedAddress>> _guestAddresses() async {
    final prefs = await SharedPreferences.getInstance();
    List<Map<String, dynamic>> read(String key) {
      final raw = prefs.getString(key);
      if (raw == null) return const [];
      return (jsonDecode(raw) as List)
          .whereType<Map>()
          .map((e) => e.cast<String, dynamic>())
          .toList();
    }

    return [
      ...read(_guestKey).map(SavedAddress.fromJson),
      ...read(_oldKey).map(SavedAddress.fromOldPhoneCopy),
    ].where((a) => a.addressLine.isNotEmpty).toList();
  }

  Future<void> _setGuestList(List<SavedAddress> list,
      {SavedAddress? defaultOne}) async {
    final next = defaultOne == null
        ? list
        : [
            for (final a in list) a.copyWith(isDefault: identical(a, defaultOne))
          ];
    await _storeGuestList(next);
    addresses.value = next;
  }

  Future<void> _storeGuestList(List<SavedAddress> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _guestKey, jsonEncode(list.map((a) => a.toBody()).toList()));
    await prefs.remove(_oldKey);
  }

  /// Saves the addresses kept on this phone to the account. One the server
  /// refuses (the list is full, say) is dropped; one that couldn't be sent
  /// waits for next time.
  Future<void> _moveGuestAddresses() async {
    final left = await _guestAddresses();
    if (left.isEmpty) return;
    final onAccount = await _repo.list();
    while (left.isNotEmpty) {
      final a = left.first;
      final known = onAccount.any((b) =>
          b.label == a.label &&
          (b.latitude - a.latitude).abs() < 0.0001 &&
          (b.longitude - a.longitude).abs() < 0.0001);
      if (!known) {
        try {
          // The account's own default stays the default.
          final saved = await _repo.create(a.copyWith(isDefault: false));
          onAccount.add(saved);
        } on ApiException catch (e) {
          if (e.statusCode != 422) break;
        }
      }
      left.removeAt(0);
      await _storeGuestList(left);
    }
  }

  // ── Where the next order goes ─────────────────────────────

  Future<void> choose(SavedAddress a) async {
    current.value = a;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('current_address', a.addressLine);
    await prefs.setString('current_city', a.city);
    await prefs.setDouble('current_lat', a.latitude);
    await prefs.setDouble('current_lng', a.longitude);
    await prefs.setString(
        'current_place', jsonEncode({...a.toBody(), 'id': a.id}));
  }

  /// The server no longer knows the picked address: keep the place, but send
  /// it as text from now on.
  Future<void> forgetCurrentId() async {
    final c = current.value;
    if (c?.id != null) await choose(_withoutId(c!));
  }

  Future<void> _loadCurrent() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final raw = prefs.getString('current_place');
      if (raw != null) {
        current.value =
            SavedAddress.fromJson((jsonDecode(raw) as Map).cast());
        return;
      }
    } catch (e) {
      debugPrint('[Addresses] stored place unreadable: $e');
    }
    // Picked in an older version of the app.
    final address = prefs.getString('current_address') ?? '';
    if (address.isEmpty) return;
    current.value = SavedAddress(
      addressLine: address,
      city: prefs.getString('current_city') ?? '',
      latitude: prefs.getDouble('current_lat') ?? 0,
      longitude: prefs.getDouble('current_lng') ?? 0,
    );
  }

  static SavedAddress _withoutId(SavedAddress a) => SavedAddress(
        label: a.label,
        labelName: a.labelName,
        addressLine: a.addressLine,
        building: a.building,
        area: a.area,
        city: a.city,
        instructions: a.instructions,
        latitude: a.latitude,
        longitude: a.longitude,
      );

  @override
  void onClose() {
    _session?.dispose();
    super.onClose();
  }
}
