import 'package:devstine_customer/models/CategoryModel.dart';
import 'package:devstine_customer/models/MenuModel.dart';
import 'package:devstine_customer/models/RestaurantModel.dart';
import 'package:devstine_customer/models/ReviewModel.dart';
import 'package:devstine_customer/services/ApiService.dart';

class RestaurantRepository {
  final _api = ApiService.instance;

  // ── GET /restaurants (Public) — live restaurants only ──────
  // Pass the customer's point to get distance / delivery time and only the
  // restaurants that deliver there; leave it out to list every live one.
  // [list] picks the variant: '' (all), 'top-rated' or 'deals' — all three
  // take the same query.
  Future<List<RestaurantModel>> getPublicRestaurants({
    String list = '',
    int page = 1,
    int perPage = 50,
    String? cuisine,
    RestaurantFilters filters = const RestaurantFilters(),
    double? lat,
    double? lng,
  }) async {
    final params = <String, String>{
      'page': page.toString(),
      'per_page': perPage.toString(),
      if (cuisine != null) 'cuisine': cuisine,
      ...filters.params,
      if (lat != null && lng != null) ...{
        'latitude': lat.toString(),
        'longitude': lng.toString(),
      },
    };
    final query = Uri(queryParameters: params).query;
    final path = list.isEmpty ? '/restaurants' : '/restaurants/$list';
    // The token, when there is one, adds which are favourites.
    final data = await _api.get('$path?$query');

    final raw = data['data'];
    final items = raw is List ? raw : <dynamic>[];

    return items
        .map((r) => RestaurantModel.fromJson(r as Map<String, dynamic>))
        .toList();
  }

  // ── GET /restaurants/top-rated (Public) — 4.0+ from 10+ reviews ──
  Future<List<RestaurantModel>> getTopRated(
          {int perPage = 10, double? lat, double? lng}) =>
      getPublicRestaurants(
          list: 'top-rated', perPage: perPage, lat: lat, lng: lng);

  // ── GET /restaurants/deals (Public) — restaurants with a running deal ──
  Future<List<RestaurantModel>> getDeals(
          {int perPage = 10, double? lat, double? lng}) =>
      getPublicRestaurants(list: 'deals', perPage: perPage, lat: lat, lng: lng);

  // ── GET /cuisines (Public) — only cuisines that are served ──
  Future<List<CategoryModel>> getCuisines({double? lat, double? lng}) async {
    final query =
        lat != null && lng != null ? '?latitude=$lat&longitude=$lng' : '';
    final data = await _api.get('/cuisines$query', auth: false);
    final raw = data['data'];
    final list = raw is List ? raw : <dynamic>[];
    return list
        .whereType<Map>()
        .map((c) => CategoryModel.fromJson(c.cast<String, dynamic>()))
        .toList();
  }

  // ── GET /restaurants/{id} (Public) — with its menu ─────────
  Future<(RestaurantModel, List<MenuCategoryModel>)> getWithMenu(String id,
      {double? lat, double? lng}) async {
    final point =
        lat != null && lng != null ? '?latitude=$lat&longitude=$lng' : '';
    final res = await _api.get('/restaurants/$id$point');
    final data = (res['data'] as Map).cast<String, dynamic>();
    final raw = data['menu'];
    final sections = raw is Map ? raw['sections'] : raw;
    return (
      RestaurantModel.fromJson(data),
      ((sections as List?) ?? const [])
          .whereType<Map>()
          .map((s) => MenuCategoryModel.fromJson(s.cast<String, dynamic>()))
          .toList()
    );
  }

  // ── GET /restaurants/{id}/reviews (Public) ─────────────────
  Future<ReviewsPage> getReviews(String id, {int page = 1, int? rating}) async {
    final res = await _api.get('/restaurants/$id/reviews?page=$page'
        '${rating == null ? '' : '&rating=$rating'}');
    return ReviewsPage(
      (res['data'] as List)
          .whereType<Map>()
          .map((r) => ReviewModel.fromJson(r.cast<String, dynamic>()))
          .toList(),
      summary: ReviewSummary.fromJson(
          ((res['summary'] as Map?) ?? const {}).cast<String, dynamic>()),
      hasMore:
          page < (int.tryParse('${(res['meta'] as Map?)?['last_page']}') ?? 1),
    );
  }

  // ── GET /restaurants/{id}/schedule-slots (Public) ──────────
  // Times an order ahead can be for, grouped by day. A slot goes back to the
  // server exactly as it came.
  Future<List<List<String>>> getSlots(String id,
      {required String type, double? lat, double? lng}) async {
    final query = Uri(queryParameters: {
      'type': type,
      if (lat != null && lng != null) ...{
        'latitude': '$lat',
        'longitude': '$lng',
      },
    }).query;
    final res = await _api.get('/restaurants/$id/schedule-slots?$query');
    return (res['data']['days'] as List)
        .whereType<Map>()
        .map((d) => (d['slots'] as List).map((s) => s.toString()).toList())
        .where((slots) => slots.isNotEmpty)
        .toList();
  }

  // ── GET /restaurants?q= (Public) — search ──────────────────
  // Matches restaurant names, cuisines and dishes; each result carries the
  // dishes that matched in matching_dishes. Paginated (meta.last_page).
  Future<RestaurantSearchPage> searchRestaurants(
    String query, {
    int page = 1,
    int perPage = 20,
    double? lat,
    double? lng,
  }) async {
    final params = <String, String>{
      'q': query,
      'page': page.toString(),
      'per_page': perPage.toString(),
      if (lat != null && lng != null) ...{
        'latitude': lat.toString(),
        'longitude': lng.toString(),
      },
    };
    final data = await _api
        .get('/restaurants?${Uri(queryParameters: params).query}');

    final raw = data['data'];
    final items = (raw is List ? raw : const [])
        .whereType<Map>()
        .map((r) => RestaurantModel.fromJson(r.cast<String, dynamic>()))
        .toList();
    final meta = data['meta'];
    final current =
        meta is Map ? int.tryParse('${meta['current_page']}') : null;
    final last = meta is Map ? int.tryParse('${meta['last_page']}') : null;
    return RestaurantSearchPage(
      items,
      hasMore: current != null && last != null
          ? current < last
          : items.length >= perPage,
    );
  }
}

/// How the customer narrowed and ordered the restaurant list.
class RestaurantFilters {
  /// rating | distance | delivery_time | delivery_fee; null for the server's
  /// own order.
  final String? sort;
  final bool openNow;
  final bool freeDelivery;
  final bool hasDeals;

  const RestaurantFilters({
    this.sort,
    this.openNow = false,
    this.freeDelivery = false,
    this.hasDeals = false,
  });

  Map<String, String> get params => {
        if (sort != null) 'sort': sort!,
        if (openNow) 'open_now': '1',
        if (freeDelivery) 'free_delivery': '1',
        if (hasDeals) 'has_deals': '1',
      };

  bool get isEmpty => !openNow && !freeDelivery && !hasDeals;
}

class ReviewsPage {
  final List<ReviewModel> items;
  final ReviewSummary summary;
  final bool hasMore;
  const ReviewsPage(this.items, {required this.summary, required this.hasMore});
}

class RestaurantSearchPage {
  final List<RestaurantModel> items;
  final bool hasMore;
  const RestaurantSearchPage(this.items, {required this.hasMore});
}
