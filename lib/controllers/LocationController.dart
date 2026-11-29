import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_constants.dart';

class LocationController extends GetxController {
  // ── Map ───────────────────────────────────────────────────
  GoogleMapController? _mapController;
  final searchTextController = TextEditingController();
  final Geocoding _geocoding = Geocoding();

  // Places Autocomplete session token — groups keystrokes + the
  // final Details call into one billed session, reset after each pick.
  String? _sessionToken;
  String _newSessionToken() {
    final rand = Random();
    return List.generate(24, (_) => rand.nextInt(16).toRadixString(16)).join();
  }

  // ── Service area: Sargodha only ─────────────────────────────
  static const double sargodhaLat = 32.0740;
  static const double sargodhaLng = 72.6861;
  static final LatLngBounds sargodhaBounds = LatLngBounds(
    southwest: const LatLng(31.95, 72.55),
    northeast: const LatLng(32.20, 72.82),
  );

  static bool isInSargodha(double latitude, double longitude) =>
      latitude >= sargodhaBounds.southwest.latitude &&
      latitude <= sargodhaBounds.northeast.latitude &&
      longitude >= sargodhaBounds.southwest.longitude &&
      longitude <= sargodhaBounds.northeast.longitude;

  void _showSargodhaOnly() {
    Get.snackbar(
        'Sargodha only', 'We currently deliver within Sargodha city only.',
        snackPosition: SnackPosition.BOTTOM,
        colorText: Colors.white,
        backgroundColor: Colors.red);
  }

  // ── State ─────────────────────────────────────────────────
  final RxDouble lat = sargodhaLat.obs;
  final RxDouble lng = sargodhaLng.obs;
  final RxString selectedAddress = ''.obs;
  final RxString selectedCity = ''.obs;
  final RxString searchQuery = ''.obs;
  final RxBool isDragging = false.obs;
  final RxBool isLocating = false.obs;
  final RxBool isReverseGeocoding = false.obs;
  final RxBool isConfirming = false.obs;

  // -1 = current location (GPS pin), 0+ = saved address index
  final RxInt selectedIndex = (-1).obs;

  // Saved addresses list — loaded from SharedPreferences
  // Each item: { label, address, city, lat, lng, isDefault }
  final RxList<Map<String, dynamic>> savedAddresses =
      <Map<String, dynamic>>[].obs;

  final RxList<Map<String, dynamic>> suggestions = <Map<String, dynamic>>[].obs;

  static const String _savedKey = 'saved_addresses';
  static const String _currentKey = 'current_address';

  @override
  void onInit() {
    super.onInit();
    _loadSavedAddresses();
    _loadCurrentLocation();
    goToMyLocation();
  }

  @override
  void onClose() {
    _mapController?.dispose();
    searchTextController.dispose();
    super.onClose();
  }

  // ── Load saved addresses from SharedPreferences ───────────
  Future<void> _loadSavedAddresses() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_savedKey);
    if (raw != null) {
      final list = jsonDecode(raw) as List<dynamic>;
      savedAddresses.value = list.cast<Map<String, dynamic>>();
    }
  }

  // ── Load last used location ───────────────────────────────
  Future<void> _loadCurrentLocation() async {
    final prefs = await SharedPreferences.getInstance();
    final address = prefs.getString('current_address') ?? '';
    if (address.isNotEmpty) {
      final savedLat = prefs.getDouble('current_lat') ?? sargodhaLat;
      final savedLng = prefs.getDouble('current_lng') ?? sargodhaLng;
      if (!isInSargodha(savedLat, savedLng)) return; // stale non-Sargodha pick
      selectedAddress.value = address;
      selectedCity.value = prefs.getString('current_city') ?? '';
      lat.value = savedLat;
      lng.value = savedLng;
    }
  }

  // ── Save addresses to SharedPreferences ───────────────────
  Future<void> _persistAddresses() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_savedKey, jsonEncode(savedAddresses.toList()));
  }

  // ── Select current location (GPS pin) ────────────────────
  void selectCurrentLocation() {
    selectedIndex.value = -1;
    goToMyLocation();
  }

  // ── Select a saved address ────────────────────────────────
  void selectSavedAddress(int index) {
    final addr = savedAddresses[index];
    selectedIndex.value = index;
    selectedAddress.value = addr['address'] ?? '';
    selectedCity.value = addr['city'] ?? '';
    lat.value = double.tryParse(addr['lat'].toString()) ?? lat.value;
    lng.value = double.tryParse(addr['lng'].toString()) ?? lng.value;

    // Animate map to saved address
    _mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(LatLng(lat.value, lng.value), 16),
    );
  }

  // ── Delete a saved address ────────────────────────────────
  void deleteAddress(int index) {
    Get.dialog(
      AlertDialog(
        title: const Text('Delete address'),
        content: const Text('Are you sure you want to remove this address?'),
        actions: [
          TextButton(onPressed: Get.back, child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Get.back();
              savedAddresses.removeAt(index);
              if (selectedIndex.value == index) {
                selectedIndex.value = -1;
              }
              _persistAddresses();
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  // ── Add new address (save current pin as new address) ─────
  void addNewAddress() {
    if (selectedAddress.value.isEmpty) {
      Get.snackbar('No location selected', 'Move the map to a location first.',
          snackPosition: SnackPosition.BOTTOM);
      return;
    }

    // Show label picker dialog
    final labels = ['Home', 'Work', 'Other'];
    Get.dialog(
      AlertDialog(
        title: const Text('Save as'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: labels
              .map((label) => ListTile(
                    leading: Icon(label == 'Home'
                        ? Icons.home_outlined
                        : label == 'Work'
                            ? Icons.work_outline
                            : Icons.location_on_outlined),
                    title: Text(label),
                    onTap: () {
                      Get.back();
                      _saveCurrentAsAddress(label);
                    },
                  ))
              .toList(),
        ),
      ),
    );
  }

  void _saveCurrentAsAddress(String label) {
    final isFirst = savedAddresses.isEmpty;
    final newAddr = {
      'label': label,
      'address': selectedAddress.value,
      'city': selectedCity.value,
      'lat': lat.value,
      'lng': lng.value,
      'isDefault': isFirst, // first saved = default
    };

    // Replace if same label exists
    final existing = savedAddresses.indexWhere((a) => a['label'] == label);
    if (existing >= 0) {
      savedAddresses[existing] = newAddr;
      selectedIndex.value = existing;
    } else {
      savedAddresses.add(newAddr);
      selectedIndex.value = savedAddresses.length - 1;
    }

    _persistAddresses();

    Get.snackbar(
      'Address saved',
      '$label — ${selectedAddress.value}',
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(seconds: 2),
    );
  }

  // ── Map callbacks ─────────────────────────────────────────
  void onMapCreated(GoogleMapController c) => _mapController = c;

  void onCameraMove(CameraPosition position) {
    lat.value = position.target.latitude;
    lng.value = position.target.longitude;
    isDragging.value = true;
    selectedIndex.value = -1; // dragging = using custom pin
  }

  void onCameraIdle() {
    isDragging.value = false;
    _reverseGeocode(lat.value, lng.value);
  }

  // ── Reverse geocode ───────────────────────────────────────
  Future<void> _reverseGeocode(double latitude, double longitude) async {
    try {
      isReverseGeocoding.value = true;
      final placemarks =
          await _geocoding.placemarkFromCoordinates(latitude, longitude);
      if (placemarks.isEmpty) return;

      final p = placemarks.first;
      final parts = <String>[
        if (p.name != null && p.name!.isNotEmpty && p.name != p.thoroughfare)
          p.name!,
        if (p.thoroughfare != null && p.thoroughfare!.isNotEmpty)
          p.thoroughfare!,
        if (p.subLocality != null && p.subLocality!.isNotEmpty) p.subLocality!,
      ].where((s) => s.isNotEmpty).toList();

      selectedAddress.value = parts.isNotEmpty
          ? parts.join(', ')
          : '${latitude.toStringAsFixed(4)}, '
              '${longitude.toStringAsFixed(4)}';
      selectedCity.value =
          p.locality ?? p.subAdministrativeArea ?? p.administrativeArea ?? '';
    } catch (e) {
      debugPrint('[Location] reverseGeocode: $e');
      selectedAddress.value = '${latitude.toStringAsFixed(4)}, '
          '${longitude.toStringAsFixed(4)}';
    } finally {
      isReverseGeocoding.value = false;
    }
  }

  // ── GPS ───────────────────────────────────────────────────
  Future<void> goToMyLocation() async {
    try {
      isLocating.value = true;

      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
        if (perm == LocationPermission.denied) return;
      }
      if (perm == LocationPermission.deniedForever) {
        Get.snackbar('Permission denied', 'Enable location in settings.',
            snackPosition: SnackPosition.BOTTOM);
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);

      if (!isInSargodha(pos.latitude, pos.longitude)) {
        _showSargodhaOnly();
        _mapController?.animateCamera(CameraUpdate.newLatLngZoom(
            const LatLng(sargodhaLat, sargodhaLng), 14));
        return;
      }

      lat.value = pos.latitude;
      lng.value = pos.longitude;
      selectedIndex.value = -1;

      _mapController?.animateCamera(
          CameraUpdate.newLatLngZoom(LatLng(pos.latitude, pos.longitude), 16));

      await _reverseGeocode(pos.latitude, pos.longitude);
    } catch (e) {
      debugPrint('[Location] GPS: $e');
    } finally {
      isLocating.value = false;
    }
  }

  // ── Search ────────────────────────────────────────────────
  // Set right before selectSuggestion() writes to searchTextController.text —
  // that assignment itself fires this TextField's onChanged (a Flutter
  // TextEditingController quirk), which would otherwise re-run the search
  // for the picked title and pop the dropdown back open.
  bool _suppressNextChange = false;

  void onSearchChanged(String value) {
    if (_suppressNextChange) {
      _suppressNextChange = false;
      return;
    }
    searchQuery.value = value;
    if (value.trim().isEmpty) {
      suggestions.clear();
      return;
    }
    _debounceSearch(value);
  }

  DateTime _lastSearch = DateTime.now();
  void _debounceSearch(String query) {
    _lastSearch = DateTime.now();
    final cap = _lastSearch;
    Future.delayed(const Duration(milliseconds: 500), () {
      if (cap == _lastSearch) _searchSuggestions(query);
    });
  }

  // Real address autocomplete via Places API, restricted to Pakistan —
  // the `geocoding` package's native forward-geocoder isn't built for
  // typeahead (partial input) and gave irrelevant/empty results.
  Future<void> _searchSuggestions(String query) async {
    if (query.trim().isEmpty) {
      suggestions.clear();
      return;
    }
    try {
      _sessionToken ??= _newSessionToken();
      final uri = Uri.https(
          'maps.googleapis.com', '/maps/api/place/autocomplete/json', {
        'input': query,
        'components': 'country:pk',
        'location': '$sargodhaLat,$sargodhaLng',
        'radius': '25000',
        'strictbounds': 'true',
        'sessiontoken': _sessionToken,
        'key': AppConstants.googleMapsApiKey,
      });
      final res = await http.get(uri);
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final status = body['status'] as String?;
      if (status != 'OK' && status != 'ZERO_RESULTS') {
        debugPrint(
            '[Location] Places autocomplete status: $status ${body['error_message']}');
      }

      final predictions = (body['predictions'] as List?) ?? [];
      suggestions.value = predictions.map((p) {
        final structured = p['structured_formatting'] as Map<String, dynamic>?;
        return {
          'place_id': p['place_id'],
          'title': (structured?['main_text'] ?? p['description'] ?? query)
              .toString(),
          'subtitle': (structured?['secondary_text'] ?? '').toString(),
        };
      }).toList();
    } catch (e) {
      debugPrint('[Location] Places autocomplete error: $e');
      suggestions.clear();
    }
  }

  Future<void> selectSuggestion(Map<String, dynamic> s) async {
    final placeId = s['place_id'] as String?;
    _suppressNextChange = true;
    searchTextController.text = s['title'] ?? '';
    searchQuery.value = s['title'] ?? '';
    suggestions.clear();
    selectedIndex.value = -1;
    if (placeId == null) return;

    try {
      isReverseGeocoding.value = true;
      final uri =
          Uri.https('maps.googleapis.com', '/maps/api/place/details/json', {
        'place_id': placeId,
        'fields': 'geometry,formatted_address,address_component,name',
        'sessiontoken': _sessionToken ?? '',
        'key': AppConstants.googleMapsApiKey,
      });
      final res = await http.get(uri);
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final result = body['result'] as Map<String, dynamic>?;
      if (result == null) return;

      final location = result['geometry']?['location'] as Map<String, dynamic>?;
      final pLat = (location?['lat'] as num?)?.toDouble();
      final pLng = (location?['lng'] as num?)?.toDouble();
      if (pLat == null || pLng == null) return;
      if (!isInSargodha(pLat, pLng)) {
        _showSargodhaOnly();
        return;
      }

      lat.value = pLat;
      lng.value = pLng;
      _mapController
          ?.animateCamera(CameraUpdate.newLatLngZoom(LatLng(pLat, pLng), 16));

      var address =
          (result['formatted_address'] as String?) ?? s['title'] ?? '';
      if (address.endsWith(', Pakistan')) {
        address = address.substring(0, address.length - ', Pakistan'.length);
      }
      selectedAddress.value = address;

      final components = (result['address_components'] as List?) ?? [];
      selectedCity.value = _cityFromComponents(components) ?? '';
    } catch (e) {
      debugPrint('[Location] Place details error: $e');
    } finally {
      isReverseGeocoding.value = false;
      _sessionToken = null;
    }
  }

  String? _cityFromComponents(List<dynamic> components) {
    for (final c in components) {
      final types = (c['types'] as List?)?.cast<String>() ?? const [];
      if (types.contains('locality')) return c['long_name'] as String?;
    }
    for (final c in components) {
      final types = (c['types'] as List?)?.cast<String>() ?? const [];
      if (types.contains('administrative_area_level_2')) {
        return c['long_name'] as String?;
      }
    }
    return null;
  }

  Future<void> searchAddress() async {
    final q = searchTextController.text.trim();
    if (q.isEmpty) return;
    await _searchSuggestions(q);
  }

  void clearSearch() {
    searchTextController.clear();
    searchQuery.value = '';
    suggestions.clear();
  }

  // ── Confirm ───────────────────────────────────────────────
  Future<void> confirmLocation() async {
    if (selectedAddress.value.isEmpty) return;
    isConfirming.value = true;

    // Save as current location in SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('current_address', selectedAddress.value);
    await prefs.setString('current_city', selectedCity.value);
    await prefs.setDouble('current_lat', lat.value);
    await prefs.setDouble('current_lng', lng.value);

    await Future.delayed(const Duration(milliseconds: 300));
    isConfirming.value = false;

    Get.back(result: {
      'address': selectedAddress.value,
      'city': selectedCity.value,
      'lat': lat.value,
      'lng': lng.value,
    });
  }
}
