import 'package:flutter/foundation.dart';
import 'package:devstine_customer/services/ApiService.dart';

class OrderRepository {
  final _api = ApiService.instance;

  // ── POST /orders/quote (Public) ───────────────────────────
  // Prices the cart exactly as POST /orders will (same body, no token), and
  // says whether it can be placed — `can_place` / `cannot_place_reason`.
  Future<Map<String, dynamic>> quote({
    required String restaurantId,
    required List<Map<String, dynamic>> items,
    double? latitude,
    double? longitude,
    String type = 'delivery',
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
      },
      auth: false,
    );
    final data = res['data'];
    if (data is Map) return data.cast<String, dynamic>();
    throw Exception('Invalid quote response');
  }

  // ── POST /orders (Token) ──────────────────────────────────
  // Returns the `data` object of the created order.
  Future<Map<String, dynamic>> placeOrder({
    required String restaurantId,
    required List<Map<String, dynamic>> items,
    required String address,
    required double latitude,
    required double longitude,
    String type = 'delivery',
    String paymentMethod = 'cash',
    String? notes,
    String? customerName,
    String? customerPhone,
  }) async {
    final body = <String, dynamic>{
      'restaurant': restaurantId,
      'type': type,
      'payment_method': paymentMethod,
      'items': items,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      if (notes != null && notes.isNotEmpty) 'notes': notes,
      if (customerName != null && customerName.isNotEmpty)
        'customer_name': customerName,
      if (customerPhone != null && customerPhone.isNotEmpty)
        'customer_phone': customerPhone,
    };

    final res = await _api.post('/orders', body);
    final data = res['data'];
    if (data is Map) return data.cast<String, dynamic>();
    throw Exception('Invalid order response');
  }

  // ── GET /orders (Token) ───────────────────────────────────
  // Handles both flat { data: [...] } and paginated { data: { data: [...] } }.
  Future<List<Map<String, dynamic>>> getOrders() async {
    final res = await _api.get('/orders');
    final raw = res['data'];
    final list = raw is Map ? raw['data'] : raw;
    if (list is List && list.isNotEmpty) debugPrint('[OrderRepository] first order: ${list.first}');
    if (list is List) return list.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList();
    return [];
  }

  // ── GET /orders/{id} (Token) ──────────────────────────────
  Future<Map<String, dynamic>> getOrder(String id) async {
    final res = await _api.get('/orders/$id');
    final data = res['data'];
    if (data is Map) return data.cast<String, dynamic>();
    throw Exception('Invalid order response');
  }
}
