import 'package:devstine_customer/models/CategoryModel.dart';
import 'package:devstine_customer/models/RestaurantModel.dart';
import 'package:devstine_customer/services/ApiService.dart';

class RestaurantRepository {
  final _api = ApiService.instance;

  // ── Get all restaurants (paginated) ──────────────────────
  Future<List<RestaurantModel>> getRestaurants({
    int page = 1,
    String? city,
    String? search,
    double? lat,
    double? lng,
  }) async {
    // Build query params
    final params = <String, String>{
      'page': page.toString(),
      if (city != null) 'city': city,
      if (search != null) 'search': search,
      if (lat != null) 'lat': lat.toString(),
      if (lng != null) 'lng': lng.toString(),
    };

    final query = params.entries
        .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
        .join('&');

    final data = await _api.get('/restaurants?$query');

    // Handle both paginated { data: { data: [...] } }
    // and flat { data: [...] } responses
    final raw = data['data'];
    List<dynamic> list;

    if (raw is Map && raw.containsKey('data')) {
      list = raw['data'] as List<dynamic>;
    } else if (raw is List) {
      list = raw;
    } else {
      list = [];
    }

    return list
        .map((r) => RestaurantModel.fromJson(r as Map<String, dynamic>))
        .toList();
  }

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
    double? lat,
    double? lng,
  }) async {
    final params = <String, String>{
      'page': page.toString(),
      'per_page': perPage.toString(),
      if (cuisine != null) 'cuisine': cuisine,
      if (lat != null && lng != null) ...{
        'latitude': lat.toString(),
        'longitude': lng.toString(),
      },
    };
    final query = Uri(queryParameters: params).query;
    final path = list.isEmpty ? '/restaurants' : '/restaurants/$list';
    final data = await _api.get('$path?$query', auth: false);

    final raw = data['data'];
    final items = raw is List ? raw : <dynamic>[];

    return items
        .map((r) => RestaurantModel.fromJson(r as Map<String, dynamic>))
        .toList();
  }

  // ── GET /restaurants/top-rated (Public) — 4.0+ from 10+ reviews ──
  Future<List<RestaurantModel>> getTopRated({int perPage = 10}) =>
      getPublicRestaurants(list: 'top-rated', perPage: perPage);

  // ── GET /restaurants/deals (Public) — restaurants with a running deal ──
  Future<List<RestaurantModel>> getDeals({int perPage = 10}) =>
      getPublicRestaurants(list: 'deals', perPage: perPage);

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

  // ── Get single restaurant by ID ───────────────────────────
  Future<RestaurantModel> getRestaurant(String id) async {
    final data = await _api.get('/restaurants/$id');

    final raw = data['data'];
    if (raw is Map<String, dynamic>) {
      return RestaurantModel.fromJson(raw);
    }
    throw Exception("Invalid restaurant data");
  }

  // ── GET /restaurants/{id}/menu (Public) ──────────────────
  // Answers { data: { restaurant, currency, sections: [...] } } — sections
  // carry the same id / name / items shape as menu categories. No sign-in
  // needed, so guests can browse every menu.
  Future<List<Map<String, dynamic>>> getMenu(String restaurantId) async {
    final data = await _api.get('/restaurants/$restaurantId/menu', auth: false);

    final raw = data['data'];
    final sections = raw is Map ? raw['sections'] : raw;
    if (sections is List) {
      return sections
          .whereType<Map>()
          .map((e) => e.cast<String, dynamic>())
          .toList();
    }
    return [];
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
        .get('/restaurants?${Uri(queryParameters: params).query}', auth: false);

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

class RestaurantSearchPage {
  final List<RestaurantModel> items;
  final bool hasMore;
  const RestaurantSearchPage(this.items, {required this.hasMore});
}
