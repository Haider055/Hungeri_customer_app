import 'package:devstine_customer/controllers/CartController.dart';
import 'package:devstine_customer/controllers/CheckoutController.dart';
import 'package:devstine_customer/services/active_orders_service.dart';
import 'package:devstine_customer/services/checkout_attempt.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import 'support.dart';

const _here = <String, Object>{
  'current_address': 'House 1',
  'current_city': 'Sargodha',
  'current_lat': 32.09,
  'current_lng': 72.68,
};

/// Opens checkout with one large pizza in the cart.
Future<CheckoutController> _openCheckout(WidgetTester t) async {
  await t.pumpWidget(GetMaterialApp(
    initialRoute: '/home',
    getPages: [
      GetPage(name: '/home', page: () => const Scaffold()),
      GetPage(
          name: '/order-success',
          page: () => const Scaffold(body: Text('placed'))),
    ],
  ));
  final cart = CartController.to;
  final pizza = sizedPizza();
  await cart.addItem(pizza, testRestaurant, variant: pizza.variants[1]);
  final c = Get.put(CheckoutController());
  await t.pumpAndSettle(const Duration(milliseconds: 500));
  return c;
}

/// Places the order, letting the retry's 2-second wait pass.
Future<void> _place(WidgetTester t, CheckoutController c) async {
  c.placeOrder();
  await t.pump(const Duration(seconds: 1));
  await t.pump(const Duration(seconds: 3));
  await t.pumpAndSettle(const Duration(seconds: 7));
  await ActiveOrdersService.to.clear(); // stops its polling timer
}

http.Response _placed(Sent _) => FakeServer.json({
      'data': {'id': 'o1', 'code': 'HG-1', 'status': 'pending', 'total': 1000}
    }, 201);

void main() {
  late FakeServer server;
  setUp(() async => server = await startApp(prefs: _here));
  tearDown(stopApp);

  testWidgets('sends the size and a one-time key', (t) async {
    final c = await _openCheckout(t);
    server.answers['POST /orders'] = _placed;
    await _place(t, c);

    final order = server.to('POST', '/orders').single;
    expect(order.body['items'], [
      {'item': 'i1', 'variant': 'v2', 'quantity': 1}
    ]);
    expect(order.headers['Idempotency-Key'],
        matches(RegExp(r'^[A-Za-z0-9_-]{8,64}$')));
    expect(find.text('placed'), findsOneWidget);
    expect(CartController.to.isEmpty, isTrue);
  });

  testWidgets('a lost answer is retried with the same key', (t) async {
    final c = await _openCheckout(t);
    var calls = 0;
    server.answers['POST /orders'] = (s) =>
        ++calls == 1 ? throw http.ClientException('dropped') : _placed(s);
    await _place(t, c);

    final keys =
        server.to('POST', '/orders').map((s) => s.headers['Idempotency-Key']);
    expect(keys, hasLength(2));
    expect(keys.toSet(), hasLength(1));
    expect(find.text('placed'), findsOneWidget);
  });

  testWidgets('leaving and reopening checkout keeps an unanswered key',
      (t) async {
    final c = await _openCheckout(t);
    server.answers['POST /orders'] = (_) => FakeServer.json({}, 500);
    await _place(t, c);
    expect(CartController.to.isEmpty, isFalse);

    await Get.delete<CheckoutController>();
    server.answers['POST /orders'] = _placed;
    final again = Get.put(CheckoutController());
    await t.pumpAndSettle(const Duration(milliseconds: 500));
    await _place(t, again);

    final sent = server.to('POST', '/orders').toList();
    expect(sent, hasLength(3));
    expect(sent.map((s) => s.headers['Idempotency-Key']).toSet(), hasLength(1));
  });

  testWidgets('a refused promo code is dropped with its reason', (t) async {
    final c = await _openCheckout(t);
    server.answers['POST /orders/quote'] = (s) => s.body['promo_code'] == null
        ? FakeServer.json(quoteJson())
        : FakeServer.json({
            'message': 'x',
            'errors': {
              'promo_code': ['That promo code is not valid here.']
            }
          }, 422);
    c.applyPromo('NOPE');
    await t.pumpAndSettle(const Duration(milliseconds: 500));

    final cart = CartController.to;
    expect(cart.promoCode.value, '');
    expect(cart.promoError.value, 'That promo code is not valid here.');
    expect(cart.total, 1000);
  });

  testWidgets('an accepted promo code goes with the order', (t) async {
    final c = await _openCheckout(t);
    c.applyPromo('WKND20');
    await t.pumpAndSettle(const Duration(milliseconds: 500));
    server.answers['POST /orders'] = _placed;
    await _place(t, c);
    expect(server.to('POST', '/orders').single.body['promo_code'], 'WKND20');
  });

  test('a changed order, or an old one, gets a new key', () {
    var now = DateTime(2027);
    final a = CheckoutAttempt(now: () => now);
    final first = a.keyFor({'x': 1});
    expect(a.keyFor({'x': 1}), first);
    final second = a.keyFor({'x': 2});
    expect(second, isNot(first));
    a.markUnconfirmed();
    expect(a.isUnconfirmed({'x': 2}), isTrue);
    now = now.add(const Duration(minutes: 11));
    expect(a.isUnconfirmed({'x': 2}), isFalse);
    expect(a.keyFor({'x': 2}), isNot(second));
  });
}
