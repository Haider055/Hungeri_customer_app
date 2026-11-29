import 'dart:convert';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../routes/app_routes.dart';

/// Reads/writes the same 'saved_addresses' key LocationController persists
/// to, so addresses added from the map picker show up here too.
class AddressesController extends GetxController {
  static const String _key = 'saved_addresses';

  final RxList<Map<String, dynamic>> addresses = <Map<String, dynamic>>[].obs;
  final RxBool isLoading = true.obs;

  @override
  void onInit() {
    super.onInit();
    loadAddresses();
  }

  Future<void> loadAddresses() async {
    isLoading.value = true;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw != null) {
      addresses.value = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    } else {
      addresses.value = [];
    }
    isLoading.value = false;
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(addresses.toList()));
  }

  Future<void> setDefault(int index) async {
    for (var i = 0; i < addresses.length; i++) {
      addresses[i]['isDefault'] = i == index;
    }
    addresses.refresh();
    await _persist();
  }

  Future<void> deleteAddress(int index) async {
    addresses.removeAt(index);
    await _persist();
  }

  Future<void> addNewAddress() async {
    await Get.toNamed(AppRoutes.locationPicker);
    await loadAddresses();
  }
}
