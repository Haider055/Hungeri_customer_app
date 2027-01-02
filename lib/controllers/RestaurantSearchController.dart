import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../Repositories/RestaurantRepository.dart';
import '../models/RestaurantModel.dart';
import '../routes/app_routes.dart';
import '../models/SavedAddress.dart';
import '../services/ApiService.dart';
import '../services/address_book.dart';
import 'HomeController.dart';

class RestaurantSearchController extends GetxController {
  final _repo = RestaurantRepository();

  final textCtrl = TextEditingController();
  final focusNode = FocusNode();
  final scrollCtrl = ScrollController();

  final RxString query = ''.obs;

  final RxList<RestaurantModel> results = <RestaurantModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxBool isLoadingMore = false.obs;
  final RxString error = ''.obs;

  final RxString searchedFor = ''.obs;

  final RxList<String> recent = <String>[].obs;

  static const int minLength = 2;
  static const int _perPage = 20;
  static const int _maxRecent = 8;
  static const String _recentKey = 'recent_searches';

  /// The results don't deliver to the customer's place.
  final RxBool notDelivering = false.obs;

  /// Where the shown results deliver to; null for anywhere.
  SavedAddress? _point;
  int _page = 1;
  bool _hasMore = false;

  /// Bumped per search so a slow, older answer can't replace a newer one.
  int _request = 0;

  /// The query being fetched right now, if any.
  String? _pending;

  /// Cuisine shortcuts for the empty screen, from the home screen's chips.
  List<String> get cuisines {
    if (!Get.isRegistered<HomeController>()) return const [];
    return Get.find<HomeController>()
        .categories
        .map((c) => c.name)
        .where((n) => n.isNotEmpty && n != 'All')
        .toList();
  }

  @override
  void onInit() {
    super.onInit();
    _loadRecent();
    textCtrl.addListener(() {
      final q = textCtrl.text.trim();
      if (q != query.value) query.value = q;
    });
    debounce(query, (_) => _search(), time: const Duration(milliseconds: 400));
    // Clearing the field resets at once rather than after the debounce.
    ever(query, (String q) {
      if (q.length < minLength) _reset();
    });
    scrollCtrl.addListener(() {
      if (scrollCtrl.position.extentAfter < 400) loadMore();
    });
  }

  // ── Searching ─────────────────────────────────────────────

  Future<void> _search({bool force = false}) async {
    final q = query.value;
    if (q.length < minLength) return;
    // Already fetching or showing this one (e.g. a tapped recent search,
    // then the debounce firing for the same text).
    if (!force &&
        (q == _pending || (q == searchedFor.value && error.value.isEmpty))) {
      return;
    }
    _pending = q;
    final request = ++_request;
    isLoading.value = true;
    error.value = '';
    try {
      final place = AddressBook.to.current.value;
      var page = await _repo.searchRestaurants(q,
          perPage: _perPage, lat: place?.latitude, lng: place?.longitude);
      // With a place the server leaves out restaurants that don't deliver
      // there. If that is all of them, show them anyway and say so.
      final elsewhere = place != null && page.items.isEmpty;
      if (elsewhere) {
        page = await _repo.searchRestaurants(q, perPage: _perPage);
      }
      if (request != _request) return;
      _page = 1;
      _hasMore = page.hasMore;
      _point = elsewhere ? null : place;
      notDelivering.value = elsewhere && page.items.isNotEmpty;
      results.assignAll(page.items);
      searchedFor.value = q;
      if (scrollCtrl.hasClients) scrollCtrl.jumpTo(0);
    } on ApiException catch (e) {
      if (request == _request) error.value = e.message;
    } catch (e) {
      debugPrint('[Search] $e');
      if (request == _request) {
        error.value = 'Could not search right now. Please try again.';
      }
    } finally {
      if (request == _request) {
        isLoading.value = false;
        _pending = null;
      }
    }
  }

  Future<void> loadMore() async {
    if (!_hasMore || isLoading.value || isLoadingMore.value) return;
    final q = searchedFor.value;
    if (q.isEmpty) return;
    final request = _request;
    isLoadingMore.value = true;
    try {
      final page = await _repo.searchRestaurants(q,
          page: _page + 1,
          perPage: _perPage,
          lat: _point?.latitude,
          lng: _point?.longitude);
      if (request != _request) return;
      _page++;
      _hasMore = page.hasMore;
      final seen = results.map((r) => r.id).toSet();
      results.addAll(page.items.where((r) => seen.add(r.id)));
    } catch (e) {
      debugPrint('[Search] load more failed: $e');
    } finally {
      isLoadingMore.value = false;
    }
  }

  void retry() => _search(force: true);

  void _reset() {
    _request++;
    _pending = null;
    results.clear();
    notDelivering.value = false;
    searchedFor.value = '';
    error.value = '';
    isLoading.value = false;
    _hasMore = false;
  }

  /// Fills the field (recent search or cuisine) and searches right away.
  void searchFor(String q) {
    textCtrl.value = TextEditingValue(
      text: q,
      selection: TextSelection.collapsed(offset: q.length),
    );
    query.value = q.trim();
    focusNode.unfocus();
    _search();
  }

  void clear() {
    textCtrl.clear();
    focusNode.requestFocus();
  }

  /// Keyboard "search" button.
  void submit() {
    focusNode.unfocus();
    if (query.value.length >= minLength) _remember(query.value);
  }

  void openRestaurant(RestaurantModel r) {
    _remember(query.value);
    Get.toNamed(AppRoutes.restaurant, arguments: r);
  }

  // ── Recent searches ───────────────────────────────────────

  Future<void> _loadRecent() async {
    final prefs = await SharedPreferences.getInstance();
    recent.assignAll(prefs.getStringList(_recentKey) ?? const []);
  }

  Future<void> _remember(String q) async {
    if (q.length < minLength) return;
    final list = [
      q,
      ...recent.where((r) => r.toLowerCase() != q.toLowerCase()),
    ].take(_maxRecent).toList();
    recent.assignAll(list);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_recentKey, list);
  }

  Future<void> removeRecent(String q) async {
    recent.remove(q);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_recentKey, recent.toList());
  }

  Future<void> clearRecent() async {
    recent.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_recentKey);
  }

  @override
  void onClose() {
    textCtrl.dispose();
    focusNode.dispose();
    scrollCtrl.dispose();
    super.onClose();
  }
}
