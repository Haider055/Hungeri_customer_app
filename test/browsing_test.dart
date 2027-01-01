import 'package:devstine_customer/controllers/CartController.dart';
import 'package:devstine_customer/controllers/CheckoutController.dart';
import 'package:devstine_customer/controllers/HomeController.dart';
import 'package:devstine_customer/controllers/MainController.dart';
import 'package:devstine_customer/Repositories/RestaurantRepository.dart';
import 'package:devstine_customer/models/MenuModel.dart';
import 'package:devstine_customer/models/OrderModel.dart';
import 'package:devstine_customer/screens/RateOrderScreen.dart';
import 'package:devstine_customer/services/active_orders_service.dart';
import 'package:devstine_customer/services/favourites_service.dart';
import 'package:devstine_customer/services/reorder.dart';
import 'package:devstine_customer/utils/schedule.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'support.dart';

Widget app([Widget? home]) => ScreenUtilInit(
      designSize: const Size(375, 812),
      builder: (_, __) => GetMaterialApp(
        initialRoute: '/home',
        getPages: [
          GetPage(name: '/home', page: () => home ?? const Scaffold()),
          GetPage(name: '/order-success', page: () => const Scaffold()),
        ],
      ),
    );

const place = {
  'current_address': 'Street 4',
  'current_lat': 32.08,
  'current_lng': 72.68,
};

Map<String, dynamic> pizzaJson() => {
      'id': 'i1',
      'name': 'Pizza',
      'price': 500,
      'variants': [
        {'id': 'v2', 'name': 'Large', 'price': 900}
      ],
      'option_groups': [
        {
          'id': 'g1',
          'name': 'Drink',
          'min_select': 1,
          'max_select': 1,
          'picks': 2,
          'options': [
            {'id': '41', 'name': 'Cola', 'price_delta': 0},
            {'id': '42', 'name': 'Lemon', 'price_delta': 0},
          ],
        }
      ],
    };

void main() {
  tearDown(stopApp);

  testWidgets('a pickup order for later sends the slot and no address',
      (t) async {
    final server = await startApp(prefs: place);
    server.answers['POST /orders'] = (_) => FakeServer.json({
          'data': {'id': 'o1', 'status': 'pending'}
        }, 201);
    await t.pumpWidget(app());
    await CartController.to.addItem(sizedPizza(), testRestaurant);
    final checkout = Get.put(CheckoutController());
    await t.pump(const Duration(seconds: 2));
    const slot = '2027-10-08T19:30:00+05:00';
    checkout.cart.setType('pickup');
    checkout.cart.setTime(slot);
    await t.pump(const Duration(seconds: 2));
    final quote = server.to('POST', '/orders/quote').last.body;
    expect([quote['type'], quote['scheduled_for'], quote['latitude']],
        ['pickup', slot, null]);

    await checkout.placeOrder();
    await t.pump(const Duration(seconds: 1));
    final body = server.to('POST', '/orders').single.body;
    expect([body['type'], body['scheduled_for']], ['pickup', slot]);
    expect(body.keys, isNot(contains('address')));
    expect(body.keys, isNot(contains('latitude')));
    await t.pumpAndSettle(const Duration(seconds: 7));
    await ActiveOrdersService.to.clear();
  });

  testWidgets('a time the server refuses is dropped with its reason',
      (t) async {
    final server = await startApp(prefs: place);
    server.answers['POST /orders/quote'] = (s) =>
        s.body['scheduled_for'] == null
            ? FakeServer.json(quoteJson())
            : FakeServer.json({
                'message': 'x',
                'errors': {
                  'scheduled_for': ['That time has passed.']
                }
              }, 422);
    await t.pumpWidget(app());
    final cart = CartController.to;
    await cart.addItem(sizedPizza(), testRestaurant);
    cart.setTime('2020-10-08T19:30:00+05:00');
    await t.pump(const Duration(seconds: 2));
    await t.pump(const Duration(seconds: 1));
    expect(cart.scheduledFor.value, isNull);
    expect(cart.scheduleError.value, 'That time has passed.');
    expect(cart.total, 1000);
  });

  test('a slot reads on the restaurant\'s clock', () {
    expect(slotClock('2026-10-08T19:30:00+05:00').hour, 19);
  });

  test('chosen options go back into their rounds', () {
    final item = MenuItemModel.fromJson(pizzaJson());
    final rounds = optionsFrom(item, [42, 42, 999]);
    expect(rounds.map((r) => '${r.roundIndex}:${r.optionNames}'),
        ['0:Lemon', '1:Lemon']);
  });

  testWidgets('ordering again fills the cart and says what was left out',
      (t) async {
    final server = await startApp();
    server.answers['GET /orders/o1/reorder'] = (_) => FakeServer.json({
          'data': {
            'restaurant': {'id': 'r1', 'name': 'Pizza Club'},
            'type': 'pickup',
            'items': [
              {
                'item': 'i1',
                'variant': 'v2',
                'quantity': 2,
                'modifiers': [41, 42]
              },
              // Today's server leaves the size out.
              {'item': 'i1', 'quantity': 1, 'modifiers': []},
            ],
            'skipped': [
              {'name': 'Lassi', 'reason': 'Lassi is sold out.'}
            ],
          }
        });
    server.answers['GET /restaurants/r1'] = (_) => FakeServer.json({
          'data': {
            'id': 'r1',
            'name': 'Pizza Club',
            'menu': [
              {
                'id': 's1',
                'name': 'Pizza',
                'items': [pizzaJson()]
              }
            ]
          }
        });
    await t.pumpWidget(app());
    Get.put(MainController());
    reorder('o1');
    await t.pumpAndSettle(const Duration(seconds: 1));

    final cart = CartController.to;
    expect(cart.orderItemsPayload, [
      {
        'item': 'i1',
        'variant': 'v2',
        'quantity': 2,
        'modifiers': ['41', '42']
      }
    ]);
    expect(cart.isPickup, isTrue);
    expect(Get.find<MainController>().tabIndex.value, MainController.cart);
    expect(find.text('Lassi is sold out.\nChoose a size for Pizza.'),
        findsOneWidget);
  });

  testWidgets('home lists what delivers, and everything when asked', (t) async {
    final server = await startApp(prefs: place);
    server.answers['GET /restaurants'] = (s) => FakeServer.json({
          'data': s.query.containsKey('latitude')
              ? []
              : [
                  {'id': 'r1', 'name': 'Pizza Club', 'is_open': true}
                ]
        });
    await t.pumpWidget(app());
    final home = Get.put(HomeController());
    await t.pump(const Duration(seconds: 1));
    expect(server.to('GET', '/restaurants').last.query['latitude'], '32.08');
    expect(home.nothingDelivers, isTrue);

    await home.showEverywhere();
    expect(home.filteredRestaurants.single.name, 'Pizza Club');

    await home.setFilters(
        const RestaurantFilters(sort: 'rating', freeDelivery: true));
    final q = server.to('GET', '/restaurants').last.query;
    expect([q['sort'], q['free_delivery']], ['rating', '1']);
  });

  testWidgets('a heart that could not be saved goes back', (t) async {
    final server = await startApp();
    await t.pumpWidget(app());
    final favourites = FavouritesService.to;
    server.answers['POST /favourites'] =
        (_) => FakeServer.json({'data': {}}, 201);
    await favourites.toggle(testRestaurant);
    expect(favourites.isFavourite(testRestaurant), isTrue);

    server.answers['DELETE /favourites/r1'] = (_) => FakeServer.json({}, 500);
    await favourites.toggle(testRestaurant);
    expect(favourites.isFavourite(testRestaurant), isTrue);
    await t.pumpAndSettle(const Duration(seconds: 7));
  });

  testWidgets('a review sends stars and thumbs', (t) async {
    t.view.physicalSize = const Size(1125, 2436);
    addTearDown(t.view.reset);
    final server = await startApp();
    server.answers['POST /orders/o1/review'] = (_) => FakeServer.json({
          'data': {'id': 'rv1', 'rating': 4}
        }, 201);
    await t.pumpWidget(app(RateOrderScreen(
        order: OrderModel.fromJson({
      'id': 'o1',
      'status': 'delivered',
      'items': [
        {'id': 'line1', 'name': 'Pizza', 'quantity': 1}
      ]
    }))));
    await t.tap(find.text('Save review'));
    await t.pump();
    expect(find.text('Tap the stars to rate your order.'), findsOneWidget);

    await t.tap(find.byTooltip('4 out of 5'));
    await t.tap(find.byTooltip('Liked Your rider'));
    await t.tap(find.byTooltip('Did not like Pizza'));
    await t.pump();
    await t.tap(find.text('Save review'));
    await t.pumpAndSettle(const Duration(seconds: 7));
    expect(server.to('POST', '/orders/o1/review').single.body, {
      'rating': 4,
      'comment': null,
      'rider_liked': true,
      'items': [
        {'item': 'line1', 'liked': false}
      ],
    });
  });
}
