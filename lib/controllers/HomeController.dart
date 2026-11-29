import 'package:devstine_customer/Repositories/RestaurantRepository.dart';
import 'package:devstine_customer/services/active_orders_service.dart';
import 'package:devstine_customer/models/OrderModel.dart';
import 'package:devstine_customer/models/CategoryModel.dart';
import 'package:devstine_customer/models/RestaurantModel.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
  late SharedPreferences pref;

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
  // Empty until the customer picks a delivery location.
  final RxString currentAddress = ''.obs;
  final RxString currentCity = ''.obs;
  final RxDouble currentLat = 0.0.obs;
  final RxDouble currentLng = 0.0.obs;

  @override
  void onInit() {
    super.onInit();
    fetchRestaurants();
  }

  // ── Fetch restaurants from API ────────────────────────────
  Future<void> fetchRestaurants() async {
    try {
      isLoading.value = true;
      pref = await SharedPreferences.getInstance();
      currentAddress.value = pref.getString('current_address') ?? '';
      error.value = '';

      // Only the main list is required; the chips and carousels are extras
      // and simply stay empty if their call fails.
      final results = await Future.wait<List<dynamic>>([
        _repo.getPublicRestaurants(),
        _optional(_repo.getCuisines()),
        _optional(_repo.getTopRated()),
        _optional(_repo.getDeals()),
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
      fromServer = await _repo.getPublicRestaurants(cuisine: name);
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

  // ── Update location from LocationPickerScreen ─────────────
  void updateLocation({
    required String address,
    required String city,
    required double lat,
    required double lng,
  }) {
    currentAddress.value = address;
    currentCity.value = city;
    currentLat.value = lat;
    currentLng.value = lng;
  }

  // ── Open location picker ──────────────────────────────────
  Future<void> openLocationPicker() async {
    final result = await Get.toNamed(AppRoutes.locationPicker);
    if (result == null) return;
    if (result is Map<String, dynamic>) {
      currentAddress.value = result['address'] ?? currentAddress.value;
      currentCity.value = result['city'] ?? currentCity.value;
      currentLat.value = result['lat'] ?? currentLat.value;
      currentLng.value = result['lng'] ?? currentLng.value;
      // Refresh restaurants for new location if needed
      await fetchRestaurants();
    }
  }

  // ── Refresh ───────────────────────────────────────────────
  @override
  Future<void> refresh() async {
    activeOrders.refresh();
    await fetchRestaurants();
  }
}
