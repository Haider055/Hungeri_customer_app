import '../utils/format.dart';
import 'OrderTotals.dart';

/// One priced line of a quote, in the order the items were sent.
class QuoteLine {
  final String name;
  final int quantity;
  final double unitPrice;
  final double lineTotal;

  const QuoteLine({
    required this.name,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
  });

  factory QuoteLine.fromJson(Map<String, dynamic> j) => QuoteLine(
        name: j['name']?.toString() ?? '',
        quantity: j['quantity'] is num ? (j['quantity'] as num).toInt() : 1,
        unitPrice: toMoney(j['unit_price']),
        lineTotal: toMoney(j['line_total']),
      );
}

/// POST /orders/quote — what the order will cost and whether it can be
/// placed, priced by the server exactly as POST /orders will price it.
class OrderQuote {
  final OrderTotals totals;

  /// `lines[]` — each item's price as the server charges it.
  final List<QuoteLine> lines;
  final bool canPlace;

  /// The deal taken off this cart, by code or automatic. Null for none.
  final String? promotionName;

  /// Ready to show as-is, e.g. "Pizza Hub does not deliver to this address."
  final String? cannotPlaceReason;

  final int? deliveryMinutesMin;
  final int? deliveryMinutesMax;

  /// The raw `delivery` block, passed on to the order confirmation screen.
  final Map<String, dynamic>? delivery;

  const OrderQuote({
    required this.totals,
    this.lines = const [],
    required this.canPlace,
    this.promotionName,
    this.cannotPlaceReason,
    this.deliveryMinutesMin,
    this.deliveryMinutesMax,
    this.delivery,
  });

  factory OrderQuote.fromJson(Map<String, dynamic> j) {
    final delivery = (j['delivery'] as Map?)?.cast<String, dynamic>();
    final minutes = delivery?['delivery_minutes'];
    int? asInt(dynamic v) => v is num ? v.toInt() : int.tryParse('$v');
    final reason = j['cannot_place_reason']?.toString().trim();
    return OrderQuote(
      totals: OrderTotals.fromJson(
          ((j['totals'] as Map?) ?? const {}).cast<String, dynamic>()),
      lines: ((j['lines'] as List?) ?? const [])
          .whereType<Map>()
          .map((l) => QuoteLine.fromJson(l.cast<String, dynamic>()))
          .toList(),
      canPlace: j['can_place'] != false,
      promotionName: j['promotion'] is Map
          ? (j['promotion'] as Map)['name']?.toString()
          : null,
      cannotPlaceReason: reason == null || reason.isEmpty ? null : reason,
      deliveryMinutesMin: minutes is Map ? asInt(minutes['min']) : null,
      deliveryMinutesMax: minutes is Map ? asInt(minutes['max']) : null,
      delivery: delivery,
    );
  }
}
