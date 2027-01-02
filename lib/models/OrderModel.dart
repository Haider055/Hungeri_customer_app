import '../utils/format.dart';
import 'OrderTotals.dart';
import 'ReviewModel.dart';

// Money fields (unit_price, line_total, subtotal, fees, total) are rupees,
// used exactly as the API sends them, as doubles. tax_percent is percentage
// points, not money.

int _toInt(dynamic v, [int fallback = 0]) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse(v?.toString() ?? '') ?? fallback;
}

int? _toIntOrNull(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toInt();
  return int.tryParse(v.toString());
}

double? _toDoubleOrNull(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString());
}

DateTime? _toDate(dynamic v) =>
    v == null ? null : DateTime.tryParse(v.toString())?.toLocal();

class OrderItemModel {
  /// The order line's id, which a review's thumbs refer to.
  final String id;
  final String name;

  /// The size sold, e.g. "Large"; null for a dish with one price.
  final String? variant;
  final double price;
  final int quantity;
  final double lineTotal;
  final String? specialNote;

  /// Names of the chosen options (size, toppings, …), if any.
  final List<String> options;

  const OrderItemModel({
    this.id = '',
    required this.name,
    this.variant,
    required this.price,
    required this.quantity,
    required this.lineTotal,
    this.specialNote,
    this.options = const [],
  });

  /// Prices exactly as the server charged them — `line_total` is the line's
  /// price (base + options) × quantity. No app maths.
  factory OrderItemModel.fromJson(Map<String, dynamic> j) {
    final rawOptions = (j['options'] as List?) ?? const [];
    return OrderItemModel(
      id: j['id']?.toString() ?? '',
      name: j['name']?.toString() ?? '',
      variant: j['variant']?.toString(),
      price: toMoney(j['unit_price'] ?? j['price']),
      quantity: _toInt(j['quantity'], 1),
      lineTotal: toMoney(j['line_total']),
      specialNote: (j['notes'] ?? j['special_note'])?.toString(),
      options: rawOptions
          .map((o) => o is Map ? (o['name'] ?? o['label'])?.toString() : '$o')
          .whereType<String>()
          .where((s) => s.isNotEmpty)
          .toList(),
    );
  }

  double get priceValue => price;
  double get lineTotalValue => lineTotal;
}

/// One step of the server's ready-made `timeline`. `done` and `current` are
/// worked out by the server, and labels already name the restaurant.
class OrderTimelineStep {
  final String key;
  final String label;
  final bool done;
  final bool current;
  final DateTime? at;

  const OrderTimelineStep({
    required this.key,
    required this.label,
    required this.done,
    required this.current,
    this.at,
  });

  factory OrderTimelineStep.fromJson(Map<String, dynamic> j) =>
      OrderTimelineStep(
        key: j['key']?.toString() ?? '',
        label: j['label']?.toString() ?? '',
        done: j['done'] == true,
        current: j['current'] == true,
        at: _toDate(j['at']),
      );
}

/// The rider, once one is on the order. [latitude]/[longitude] are live from
/// the moment the rider accepts until the order is done, and null otherwise.
class OrderRider {
  final String name;
  final String? phone;
  final double? latitude;
  final double? longitude;
  final DateTime? locationAt;

  /// 'restaurant' until the food is picked up, then 'customer'.
  final String? headingTo;
  final double? distanceKm;
  final int? etaMinutes;

  const OrderRider({
    required this.name,
    this.phone,
    this.latitude,
    this.longitude,
    this.locationAt,
    this.headingTo,
    this.distanceKm,
    this.etaMinutes,
  });

  bool get hasLocation => latitude != null && longitude != null;

  /// "On the way to you · 3.4 km · about 11 min", with whatever is known.
  String get progressText => [
        headingTo == 'restaurant' ? 'Going to the restaurant' : 'On the way to you',
        if (distanceKm != null) '${distanceKm!.toStringAsFixed(1)} km',
        if (etaMinutes != null) 'about $etaMinutes min',
      ].join(' · ');

  /// The same rider at the position a `rider.location` event carries.
  OrderRider movedTo(Map<String, dynamic> location) => OrderRider.fromJson(
      {'name': name, 'phone': phone, 'location': location});

  factory OrderRider.fromJson(Map<String, dynamic> j) {
    final loc = j['location'] is Map ? j['location'] as Map : null;
    final phone = j['phone']?.toString().trim();
    return OrderRider(
      name: j['name']?.toString() ?? 'Your rider',
      phone: phone == null || phone.isEmpty ? null : phone,
      latitude: _toDoubleOrNull(loc?['latitude']),
      longitude: _toDoubleOrNull(loc?['longitude']),
      locationAt: _toDate(loc?['at']),
      headingTo: loc?['heading_to']?.toString(),
      distanceKm: _toDoubleOrNull(loc?['distance_km']),
      etaMinutes: _toIntOrNull(loc?['eta_minutes']),
    );
  }
}

class OrderModel {
  // Order ids are 26-character ULID strings (e.g. 01K6Z5Z94KPS34T8XW2QJ3M7HD).
  final String id;
  final String orderNumber;

  /// 'delivery' or 'pickup'.
  final String type;
  final String restaurantId;
  final String deliveryAddress;
  final String deliveryCity;
  final OrderTotals totals;
  final String status;
  final String? serverStatusLabel;
  final bool? isFinal;
  final String paymentMethod;
  final String paymentStatus;
  final String? specialInstructions;
  final String? cancellationReason;

  /// 'customer', 'platform' (Hungeri) or 'vendor'; null while it's running.
  final String? cancelledBy;

  /// The food went out and came back: refused, or nobody to hand it to.
  final bool deliveryFailed;

  /// When it should arrive (or be ready, for pickup).
  final DateTime? promisedAt;

  /// Set when it was ordered ahead for a chosen time.
  final DateTime? scheduledFor;

  /// Set by the restaurant when it accepts; null before that.
  final int? preparationMinutes;

  /// Delivery estimate from the quote (min–max minutes), when known.
  final int? etaMin;
  final int? etaMax;

  /// True only until the restaurant answers. Drive any cancel button off
  /// this, not off [status].
  final bool canCancel;
  final List<OrderTimelineStep> timeline;

  /// Whether the server takes a review, or a problem report, right now.
  final bool canReview;
  final bool canReportIssue;
  final ReviewModel? review;
  final OrderRider? rider;
  final DateTime createdAt;
  final Map<String, dynamic> restaurant;
  final List<OrderItemModel> items;

  const OrderModel({
    required this.id,
    required this.orderNumber,
    this.type = 'delivery',
    required this.restaurantId,
    required this.deliveryAddress,
    required this.deliveryCity,
    required this.totals,
    required this.status,
    this.serverStatusLabel,
    this.isFinal,
    required this.paymentMethod,
    required this.paymentStatus,
    this.specialInstructions,
    this.cancellationReason,
    this.cancelledBy,
    this.deliveryFailed = false,
    this.promisedAt,
    this.scheduledFor,
    this.preparationMinutes,
    this.etaMin,
    this.etaMax,
    this.canCancel = false,
    this.timeline = const [],
    this.canReview = false,
    this.canReportIssue = false,
    this.review,
    this.rider,
    required this.createdAt,
    required this.restaurant,
    required this.items,
  });

  // Reads the v1 order shape (code, total, placed_at, is_final, …) and falls
  // back to the older field names (order_number, total_amount, created_at, …).
  factory OrderModel.fromJson(Map<String, dynamic> j) {
    final restaurant = (j['restaurant'] as Map?)?.cast<String, dynamic>() ?? {};
    final minutes = j['delivery_minutes'];
    final items = ((j['items'] as List?) ?? [])
        .map((i) => OrderItemModel.fromJson(i as Map<String, dynamic>))
        .toList();
    return OrderModel(
      id: j['id']?.toString() ?? '',
      orderNumber: (j['code'] ?? j['order_number'])?.toString() ?? '',
      type: j['type']?.toString() ?? 'delivery',
      restaurantId:
          (restaurant['id'] ?? j['restaurant_id'])?.toString() ?? '',
      deliveryAddress: j['delivery_address']?.toString() ?? '',
      deliveryCity: j['delivery_city']?.toString() ?? '',
      // The order's bill exactly as the server saved and charged it.
      totals: OrderTotals.fromJson(j),
      status: j['status']?.toString() ?? 'pending',
      serverStatusLabel: j['status_label']?.toString(),
      isFinal: j['is_final'] is bool ? j['is_final'] as bool : null,
      paymentMethod: j['payment_method']?.toString() ?? 'cash',
      paymentStatus: j['payment_status']?.toString() ?? 'pending',
      specialInstructions:
          (j['notes'] ?? j['special_instructions'])?.toString(),
      cancellationReason: j['cancellation_reason']?.toString(),
      cancelledBy: j['cancelled_by']?.toString(),
      deliveryFailed: j['delivery_failed'] == true,
      promisedAt: _toDate(j['promised_at']),
      scheduledFor: _toDate(j['scheduled_for']),
      preparationMinutes: _toIntOrNull(j['preparation_minutes']),
      etaMin: minutes is Map ? _toIntOrNull(minutes['min']) : null,
      etaMax: minutes is Map ? _toIntOrNull(minutes['max']) : null,
      canCancel: j['can_cancel'] == true,
      canReview: j['can_review'] == true,
      canReportIssue: j['can_report_issue'] == true,
      review: j['review'] is Map
          ? ReviewModel.fromJson((j['review'] as Map).cast<String, dynamic>())
          : null,
      timeline: ((j['timeline'] as List?) ?? const [])
          .whereType<Map>()
          .map((s) => OrderTimelineStep.fromJson(s.cast<String, dynamic>()))
          .toList(),
      rider: j['rider'] is Map
          ? OrderRider.fromJson((j['rider'] as Map).cast<String, dynamic>())
          : null,
      createdAt: _toDate(j['placed_at'] ?? j['created_at']) ?? DateTime.now(),
      restaurant: restaurant,
      items: items,
    );
  }

  bool get isPickup => type == 'pickup';

  /// Headline for an order that ended without reaching the customer.
  String get endedTitle {
    if (deliveryFailed) return 'We could not deliver your order';
    if (status == 'rejected') return '$restaurantName could not take your order';
    if (cancelledBy == 'customer') return 'You cancelled this order';
    if (_restaurantSilent) return '$restaurantName did not answer in time';
    return 'Your order was cancelled';
  }

  /// What the customer should know under [endedTitle], or null.
  String? get endedDetail {
    if (_restaurantSilent) {
      return 'We cancelled the order for you. There is nothing to pay.';
    }
    if (cancelledBy == 'customer') return null;
    final reason = cancellationReason;
    // "Other" tells the customer nothing.
    return reason == null || reason.isEmpty || reason == 'Other'
        ? null
        : '$reason.';
  }

  /// Hungeri cancelled it because the restaurant never answered. The API
  /// sends the reason as its label.
  bool get _restaurantSilent =>
      cancelledBy == 'platform' &&
      cancellationReason == 'Restaurant did not respond';

  /// This order with its rider moved, without a re-fetch.
  OrderModel withRider(OrderRider rider) => OrderModel(
        id: id,
        orderNumber: orderNumber,
        type: type,
        restaurantId: restaurantId,
        deliveryAddress: deliveryAddress,
        deliveryCity: deliveryCity,
        totals: totals,
        status: status,
        serverStatusLabel: serverStatusLabel,
        isFinal: isFinal,
        paymentMethod: paymentMethod,
        paymentStatus: paymentStatus,
        specialInstructions: specialInstructions,
        cancellationReason: cancellationReason,
        cancelledBy: cancelledBy,
        deliveryFailed: deliveryFailed,
        promisedAt: promisedAt,
        scheduledFor: scheduledFor,
        preparationMinutes: preparationMinutes,
        etaMin: etaMin,
        etaMax: etaMax,
        canCancel: canCancel,
        canReview: canReview,
        canReportIssue: canReportIssue,
        review: review,
        timeline: timeline,
        rider: rider,
        createdAt: createdAt,
        restaurant: restaurant,
        items: items,
      );

  double get subtotalValue => totals.subtotal;
  double get deliveryFeeValue => totals.deliveryFee;
  double get totalValue => totals.total;

  /// "25–35 min" from the quote, else the kitchen's prep time, else null
  /// (nothing made up).
  String? get etaText {
    if (etaMin != null && etaMax != null && etaMax! > etaMin!) {
      return '$etaMin–$etaMax min';
    }
    if (etaMin != null) return '$etaMin min';
    if (preparationMinutes != null) return '$preparationMinutes min';
    return null;
  }

  String get restaurantName => restaurant['name']?.toString() ?? 'Restaurant';
  String? get restaurantLogo => restaurant['logo_url']?.toString();
  String? get restaurantCover => restaurant['cover_url']?.toString();

  // Backends vary on spelling/terminal states — treat all of these as finished.
  bool get isCancelled =>
      const ['cancelled', 'canceled', 'rejected', 'failed'].contains(status);
  bool get isDelivered => const ['delivered', 'completed'].contains(status);

  /// Still in progress — counts toward the active-order limit. The server's
  /// `is_final` wins when present.
  bool get isActive => isFinal != null ? !isFinal! : !isCancelled && !isDelivered;

  static const List<String> _flow = [
    'pending',
    'accepted',
    'preparing',
    'ready',
    'picked_up',
    'delivered',
  ];

  /// Index of current status within the normal flow (-1 if cancelled).
  /// Only used when the server sent no [timeline] (e.g. the orders list).
  int get statusStep {
    if (isCancelled) return -1;
    if (isDelivered) return _flow.length - 1;
    final s = status == 'dispatched' ? 'picked_up' : status;
    return _flow.indexOf(s).clamp(0, _flow.length - 1);
  }

  String get statusLabel {
    switch (status) {
      case 'pending':
        return 'Order placed';
      case 'accepted':
        return scheduledFor != null ? 'Accepted for later' : 'Accepted by restaurant';
      case 'preparing':
        return 'Preparing your food';
      case 'ready':
        return isPickup ? 'Ready to collect' : 'Ready, waiting for the rider';
      case 'picked_up':
      case 'dispatched':
        return isPickup ? 'Collected' : 'On the way';
      case 'delivered':
        return isPickup ? 'Collected' : 'Delivered';
      case 'rejected':
        return 'Declined by restaurant';
      case 'cancelled':
        if (deliveryFailed) return 'Delivery failed';
        if (_restaurantSilent) return 'Cancelled, no answer';
        return 'Cancelled';
      default:
        return serverStatusLabel ?? status;
    }
  }
}
