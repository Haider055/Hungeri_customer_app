import 'package:intl/intl.dart';

final _moneyFmt = NumberFormat('#,##0.0#', 'en_US');

/// Rupees as a decimal, always with at least one decimal place:
/// 1810 -> "1,810.0", 1230.5 -> "1,230.5", 1230.99 -> "1,230.99".
String fmtMoney(num amount) {
  // Round to paisa first, so float noise from cart maths (e.g.
  // 0.1 + 0.2) doesn't show up as a stray ".01".
  final paisa = (amount * 100).round();
  return _moneyFmt.format(paisa / 100);
}

/// Money from the API, in rupees (it sends `X-Money-Units: major`).
/// Accepts a number or a numeric string, and always parses as a decimal:
/// JSON drops a trailing ".0", so 1560 is still Rs 1,560.00.
double toMoney(dynamic v) {
  if (v is num) return v.toDouble();
  return double.tryParse(v?.toString() ?? '') ?? 0.0;
}

/// A server price, or "…" while it is still being fetched.
String fmtMoneyOr(num? amount) => amount == null ? '…' : fmtMoney(amount);
