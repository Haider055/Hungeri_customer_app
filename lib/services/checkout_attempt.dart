import 'dart:convert';
import 'dart:math';

/// The one-time key that goes with POST /orders, so a checkout sent twice on
/// a weak connection makes one order.
///
/// The key belongs to the exact order being sent: sending the same body again
/// reuses it, and any change makes a new one. When an answer never arrived
/// the order may exist, so the key is kept — even if the customer leaves
/// checkout and comes back — until the server gives a clear answer.
class CheckoutAttempt {
  CheckoutAttempt({DateTime Function()? now}) : _now = now ?? DateTime.now;

  /// After this long, the same basket is a new order rather than a retry.
  static const Duration retryWindow = Duration(minutes: 10);

  final DateTime Function() _now;
  String? _key;
  String? _body;
  DateTime? _unconfirmedAt;

  /// The key for [body]: the same one for the same body, else a new one.
  String keyFor(Map<String, dynamic> body) {
    final encoded = jsonEncode(body);
    if (_key == null || _body != encoded || _expired) {
      _key = _newKey();
      _body = encoded;
      _unconfirmedAt = null;
    }
    return _key!;
  }

  /// True when [body] was sent and no answer came back.
  bool isUnconfirmed(Map<String, dynamic> body) =>
      _unconfirmedAt != null && !_expired && _body == jsonEncode(body);

  void markUnconfirmed() => _unconfirmedAt ??= _now();

  /// The server answered: the next order gets its own key.
  void finish() {
    _key = null;
    _body = null;
    _unconfirmedAt = null;
  }

  /// Checkout was opened. Keeps the key only for an order still in doubt.
  void open() {
    if (_unconfirmedAt == null || _expired) finish();
  }

  bool get _expired =>
      _unconfirmedAt != null && _now().difference(_unconfirmedAt!) > retryWindow;

  /// 32 hex characters; the server takes 8 to 64 letters, digits, - or _.
  static String _newKey() {
    final rnd = Random.secure();
    return List.generate(
        16, (_) => rnd.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
  }
}
