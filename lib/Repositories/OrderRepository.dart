import 'package:devstine_customer/services/ApiService.dart';

class OrderRepository {
  final _api = ApiService.instance;

  // ── POST /orders/quote (Public) ───────────────────────────
  // Prices the cart exactly as POST /orders will (same body), and says
  // whether it can be placed — `can_place` / `cannot_place_reason`.
  Future<Map<String, dynamic>> quote({
    required String restaurantId,
    required List<Map<String, dynamic>> items,
    double? latitude,
    double? longitude,
    String type = 'delivery',
    String? promoCode,
  }) async {
    final res = await _api.post(
      '/orders/quote',
      {
        'restaurant': restaurantId,
        'type': type,
        'items': items,
        if (latitude != null && longitude != null) ...{
          'latitude': latitude,
          'longitude': longitude,
        },
        if (promoCode != null) 'promo_code': promoCode,
      },
      auth: false,
    );
    final data = res['data'];
    if (data is Map) return data.cast<String, dynamic>();
    throw Exception('Invalid quote response');
  }

  // ── POST /orders (Token) ──────────────────────────────────
  // Returns the `data` object of the created order. [idempotencyKey] makes
  // sending the same [body] again safe: the server answers with the order
  // the first try made instead of making a second one.
  Future<Map<String, dynamic>> placeOrder(
    Map<String, dynamic> body, {
    required String idempotencyKey,
  }) async {
    final res = await _api.post('/orders', body,
        headers: {'Idempotency-Key': idempotencyKey});
    final data = res['data'];
    if (data is Map) return data.cast<String, dynamic>();
    throw Exception('Invalid order response');
  }

  // ── GET /orders (Token) — newest first, 20 a page ─────────
  Future<List<Map<String, dynamic>>> getOrders() async =>
      (await getOrdersPage(1)).items;

  Future<OrdersPage> getOrdersPage(int page) async {
    final res = await _api.get('/orders?page=$page');
    final raw = res['data'];
    final items = (raw is List ? raw : const [])
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList();
    final meta = res['meta'];
    final last = meta is Map ? int.tryParse('${meta['last_page']}') : null;
    return OrdersPage(items, hasMore: last != null && page < last);
  }

  // ── POST /orders/{id}/cancel (Token) ──────────────────────
  // Only while the restaurant hasn't answered; afterwards it's a 422.
  Future<Map<String, dynamic>> cancelOrder(String id, {String? reason}) async {
    final res = await _api.post('/orders/$id/cancel', {
      if (reason != null && reason.isNotEmpty) 'reason': reason,
    });
    return (res['data'] as Map).cast<String, dynamic>();
  }

  // ── GET /orders/{id} (Token) ──────────────────────────────
  Future<Map<String, dynamic>> getOrder(String id) async {
    final res = await _api.get('/orders/$id');
    final data = res['data'];
    if (data is Map) return data.cast<String, dynamic>();
    throw Exception('Invalid order response');
  }
}

class OrdersPage {
  final List<Map<String, dynamic>> items;
  final bool hasMore;
  const OrdersPage(this.items, {required this.hasMore});
}
