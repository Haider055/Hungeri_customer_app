import '../utils/format.dart';

/// One line of a bill, e.g. ("VAT", 149). Discounts are negative.
class BillLine {
  final String label;
  final double amount;
  const BillLine(this.label, this.amount);
}

/// The money block shared by an order and a quote (POST /orders/quote's
/// `totals`). All amounts are rupees; [taxPercent] is percentage points.
class OrderTotals {
  final double subtotal;
  final double discountTotal;
  final double deliveryFee;
  final double packagingFee;
  final double platformFee;
  final double taxTotal;
  final double taxPercent;
  final double total;

  const OrderTotals({
    required this.subtotal,
    this.discountTotal = 0,
    this.deliveryFee = 0,
    this.packagingFee = 0,
    this.platformFee = 0,
    this.taxTotal = 0,
    this.taxPercent = 0,
    required this.total,
  });

  factory OrderTotals.fromJson(Map<String, dynamic> j) => OrderTotals(
        subtotal: toMoney(j['subtotal']),
        discountTotal: toMoney(j['discount_total']),
        deliveryFee: toMoney(j['delivery_fee']),
        packagingFee: toMoney(j['packaging_fee']),
        platformFee: toMoney(j['platform_fee']),
        taxTotal: toMoney(j['tax_total']),
        taxPercent: toMoney(j['tax_percent']),
        total: toMoney(j['total'] ?? j['total_amount']),
      );

  /// The rows between the items and the total, as the server priced them.
  /// Rows that are zero are left out, except the subtotal and delivery fee.
  List<BillLine> get lines => [
        BillLine('Subtotal', subtotal),
        if (discountTotal > 0) BillLine('Discount', -discountTotal),
        BillLine('Delivery', deliveryFee),
        if (packagingFee > 0) BillLine('Packaging', packagingFee),
        if (platformFee > 0) BillLine('Platform fee', platformFee),
        // Labelled "VAT", amount only — the rate is never shown.
        if (taxTotal > 0) BillLine('VAT', taxTotal),
      ];
}

/// "Rs 1,810.0", or "−Rs 143.94" for a discount.
String fmtBillAmount(double amount) =>
    amount < 0 ? '−Rs ${fmtMoney(-amount)}' : 'Rs ${fmtMoney(amount)}';
