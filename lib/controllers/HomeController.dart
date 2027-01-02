import 'package:devstine_customer/Repositories/RestaurantRepository.dart';
import 'package:devstine_customer/services/active_orders_service.dart';
import 'package:devstine_customer/models/OrderModel.dart';
import 'package:devstine_customer/models/CategoryModel.dart';
import 'package:devstine_customer/models/RestaurantModel.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import '../models/SavedAddress.dart';
import '../services/ApiService.dart';
import '../services/address_book.dart';
import '../services/session_service.dart';
import '../routes/app_routes.dart';

class HomeController extends GetxController {
  final _repo = RestaurantRepository();

  // In-progress orders (up to ActiveOrdersService.maxActive). Shown as
  // "Track" banners — they never block browsing or adding to the cart.
  final ActiveOrdersService activeOrders = ActiveOrdersService.to;

  /// Newest in-progress order, or null.
  Rxn<OrderModel> get activeOrder => activeOrders.newest;

  // ── Observables ───────────────────────────────────────────
  final RxList<RestaurantModel> restaurants = <RestaurantModel>[].obs;
  final RxList<RestaurantModel> filteredRestaurants = <RestaurantModel>[].obs;
  final RxBool isLoading = true.obs;
  final RxString error = ''.obs;
  final RxInt selectedCategoryIndex = 0.obs;

  /// Cuisine chips: "All" first, then GET /cuisines.
  final RxList<CategoryModel> categories = <CategoryModel>[].obs;
  static const CategoryModel _allCategory = CategoryModel(id: '', name: 'All');

  /// GET /restaurants/top-rated and GET /restaurants/deals.
  final RxList<RestaurantModel> topRated = <RestaurantModel>[].obs;
  final RxList<RestaurantModel> deals = <RestaurantModel>[].obs;

  /// Restaurants for the selected cuisine chip; null when "All" is selected.
  List<RestaurantModel>? _cuisineResults;
  final RxBool isFilteringCuisine = false.obs;
  int _cuisineRequest = 0;

  // Anchors the "Near You" restaurant list so selecting a category can
  // scroll it into view.
  final GlobalKey restaurantsSectionKey = GlobalKey();

  // Location shown in AppBar
  /// Where to deliver; null until the customer picks a place.
  SavedAddress? get place => AddressBook.to.current.value;

  /// Sorting and filters for the "Near You" list.
  final Rx<RestaurantFilters> filters = const RestaurantFilters().obs;

  /// True once the customer asked to see restaurants that don't deliver to
  /// their place too.
  final RxBool showAll = false.obs;

  /// The point to list restaurants for. With one, the server only answers
  /// with restaurants that deliver there.
  double? get _lat => showAll.value ? null : place?.latitude;
  double? get _lng => showAll.value ? null : place?.longitude;

  /// Nothing delivers to the chosen place, filters or not.
  bool get nothingDelivers =>
      _lat != null && restaurants.isEmpty && filters.value.isEmpty;

  final List<Worker> _workers = [];

  @override
  void onInit() {
    super.onInit();
    // A new place changes the list; signing in or out changes the hearts.
    final reload = 0.obs;
    _workers.addAll([
      ever(AddressBook.to.current, (place) {
        final point = (place?.latitude, place?.longitude);
        if (point == _loadedFor) return;
        _loadedFor = point;
        showAll.value = false;
        reload.value++;
      }),
      ever(SessionService.to.isLoggedIn, (_) => reload.value++),
      debounce(reload, (_) => fetchRestaurants(),
          time: const Duration(milliseconds: 300)),
    ]);
    fetchRestaurants();
  }

  (double?, double?)? _loadedFor;

  @override
  void onClose() {
    for (final w in _workers) {
      w.dispose();
    }
    super.onClose();
  }

  // ── Fetch restaurants from API ────────────────────────────
  Future<void> fetchRestaurants() async {
    try {
      isLoading.value = true;
      error.value = '';
      await AddressBook.to.ready;
      _loadedFor = (place?.latitude, place?.longitude);

      // Only the main list is required; the chips and carousels are extras
      // and simply stay empty if their call fails.
      final results = await Future.wait<List<dynamic>>([
        _list(),
        _optional(_repo.getCuisines(lat: _lat, lng: _lng)),
        _optional(_repo.getTopRated(lat: _lat, lng: _lng)),
        _optional(_repo.getDeals(lat: _lat, lng: _lng)),
      ]);

      restaurants.value = (results[0] as List<RestaurantModel>)
          .where((r) => r.isApproved)
          .toList();
      categories.value = [
        _allCategory,
        ...results[1].cast<CategoryModel>(),
      ];
      topRated.value = results[2].cast<RestaurantModel>();
      deals.value = results[3].cast<RestaurantModel>();

      // Keep the selected chip across refreshes when it still exists.
      if (selectedCategoryIndex.value >= categories.length) {
        selectedCategoryIndex.value = 0;
      }
      await _loadCuisine();
    } on Exception catch (e) {
      error.value = e.toString();
      debugPrint('[HomeController] ApiException: ${e.toString()}');
    } catch (e, stack) {
      error.value = 'Could not load restaurants. Please try again.';
      debugPrint('[HomeController] error: $e\n$stack');
    } finally {
      isLoading.value = false;
    }
  }

  Future<List<RestaurantModel>> _list({String? cuisine}) =>
      _repo.getPublicRestaurants(
          cuisine: cuisine, filters: filters.value, lat: _lat, lng: _lng);

  /// Reloads only the "Near You" list.
  Future<void> setFilters(RestaurantFilters f) async {
    filters.value = f;
    isFilteringCuisine.value = true;
    try {
      final list = await _list();
      if (!identical(filters.value, f)) return; // changed again meanwhile
      restaurants.value = list.where((r) => r.isApproved).toList();
      await _loadCuisine();
    } on ApiException catch (e) {
      if (!identical(filters.value, f)) return;
      isFilteringCuisine.value = false;
      Get.snackbar('Could not update the list', e.message,
          snackPosition: SnackPosition.BOTTOM);
    }
  }

  Future<void> showEverywhere() {
    showAll.value = true;
    return fetchRestaurants();
  }

  Future<List<T>> _optional<T>(Future<List<T>> call) async {
    try {
      return await call;
    } catch (e) {
      debugPrint('[HomeController] optional section failed: $e');
      return <T>[];
    }
  }

  // ── Active orders ─────────────────────────────────────────
  Future<void> openOrder(OrderModel order) async {
    await Get.toNamed(AppRoutes.orderDetail, arguments: order);
  }

  /// Opens the newest in-progress order's tracking screen.
  Future<void> openActiveOrder() async {
    final order = activeOrder.value;
    if (order != null) await openOrder(order);
  }

  // ── Restaurant list ───────────────────────────────────────
  // The selected cuisine's restaurants, or all. Text search has its own
  // screen (SearchScreen, GET /restaurants?q=).
  void _applyFilter() {
    filteredRestaurants.value = List.from(_cuisineResults ?? restaurants);
  }

  // ── "Most Popular" carousel ───────────────────────────────
  // GET /restaurants/top-rated only lists restaurants rated 4.0+ from 10+
  // reviews; until some qualify, fall back to sorting the loaded list.
  List<RestaurantModel> get popularRestaurants {
    if (topRated.isNotEmpty) return topRated.take(8).toList();
    final list = List<RestaurantModel>.from(restaurants);
    list.sort((a, b) => b.ratingValue.compareTo(a.ratingValue));
    return list.take(8).toList();
  }

  // ── Cuisine chip filter ───────────────────────────────────
  Future<void> selectCategory(int index) async {
    if (index == selectedCategoryIndex.value) return;
    selectedCategoryIndex.value = index;
    _scrollToRestaurants();
    await _loadCuisine();
  }

  /// Loads restaurants for the selected chip via GET /restaurants?cuisine=.
  ///
  /// The server currently matches the cuisine name case-sensitively against
  /// each restaurant's own spelling ("Biryani" from /cuisines vs "biryani"
  /// on the restaurant), so it can miss restaurants. Server results are
  /// merged with a case-insensitive match over the loaded list until that
  /// is fixed on the backend.
  Future<void> _loadCuisine() async {
    final request = ++_cuisineRequest;
    final index = selectedCategoryIndex.value;
    if (index == 0 || index >= categories.length) {
      _cuisineResults = null;
      isFilteringCuisine.value = false;
      _applyFilter();
      return;
    }

    final name = categories[index].name;
    isFilteringCuisine.value = true;
    List<RestaurantModel> fromServer = const [];
    try {
      fromServer = await _list(cuisine: name);
    } catch (e) {
      debugPrint('[HomeController] cuisine filter failed: $e');
    }
    if (request != _cuisineRequest) return; // a newer chip was tapped

    final seen = <String>{};
    _cuisineResults = [
      ...fromServer,
      ...restaurants.where((r) => r.servesCuisine(name)),
    ].where((r) => seen.add(r.id)).toList();
    isFilteringCuisine.value = false;
    _applyFilter();
  }

  // Brings the "Near You" list into view once its section has laid out.
  void _scrollToRestaurants() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = restaurantsSectionKey.currentContext;
      if (ctx == null) return;
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    });
  }

  // ── Open location picker ──────────────────────────────────
  Future<void> openLocationPicker() async {
    // A new place reloads the list by itself.
    await Get.toNamed(AppRoutes.locationPicker);
  }

  // ── Refresh ───────────────────────────────────────────────
  @override
  Future<void> refresh() async {
    activeOrders.refresh();
    await fetchRestaurants();
  }
}
