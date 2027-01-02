import 'dart:convert';

import 'package:devstine_customer/controllers/CartController.dart';
import 'package:devstine_customer/models/MenuModel.dart';
import 'package:devstine_customer/models/RestaurantModel.dart';
import 'package:devstine_customer/services/ApiService.dart';
import 'package:devstine_customer/services/active_orders_service.dart';
import 'package:devstine_customer/services/address_book.dart';
import 'package:devstine_customer/services/favourites_service.dart';
import 'package:devstine_customer/services/inbox_service.dart';
import 'package:devstine_customer/services/session_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// One request the app made.
class Sent {
  final String method;
  final String path;
  final Map<String, String> query;
  final Map<String, String> headers;
  final Map<String, dynamic> body;
  Sent(http.Request r)
      : method = r.method,
        path = r.url.path.replaceFirst('/api/v1/customer', ''),
        query = r.url.queryParameters,
        headers = r.headers,
        body = r.body.isEmpty || !r.body.startsWith('{')
            ? {}
            : jsonDecode(r.body) as Map<String, dynamic>;
}

/// A stand-in for the server. [answers] maps "METHOD /path" to a reply;
/// anything else is a 404. Every request lands in [sent].
class FakeServer {
  final List<Sent> sent = [];
  final Map<String, http.Response Function(Sent)> answers = {};

  void install() {
    ApiService.testClient = MockClient((r) async {
      final s = Sent(r);
      sent.add(s);
      final answer = answers['${s.method} ${s.path}'];
      return answer == null ? json({'message': 'Not found'}, 404) : answer(s);
    });
  }

  Iterable<Sent> to(String method, String path) =>
      sent.where((s) => s.method == method && s.path == path);

  static http.Response json(Object body, [int status = 200]) =>
      http.Response(jsonEncode(body), status,
          headers: {'content-type': 'application/json; charset=utf-8'});
}

Map<String, dynamic> quoteJson({Map<String, dynamic>? promotion}) => {
      'data': {
        'lines': [
          {'name': 'Pizza', 'quantity': 1, 'unit_price': 900, 'line_total': 900}
        ],
        'totals': {'subtotal': 900, 'delivery_fee': 100, 'total': 1000},
        'promotion': promotion,
        'can_place': true,
        'delivery': {
          'delivery_minutes': {'min': 25, 'max': 35}
        },
      }
    };

/// Signed in, with an empty phone and the app-wide services in place.
Future<FakeServer> startApp(
    {Map<String, Object> prefs = const {}, bool guest = false}) async {
  Get.testMode = true;
  FlutterSecureStorage.setMockInitialValues(
      guest ? {} : {'auth_token': '1|abc'});
  SharedPreferences.setMockInitialValues(prefs);
  final server = FakeServer()..install();
  server.answers['GET /auth/me'] = (_) => FakeServer.json({
        'data': {'id': 'u1', 'first_name': 'Ayesha', 'phone': '+923001234567'}
      });
  server.answers['GET /addresses'] = (_) => FakeServer.json({'data': []});
  server.answers['GET /notifications/unread-count'] = (_) => FakeServer.json({
        'data': {'unread': 0}
      });
  server.answers['GET /orders'] = (_) => FakeServer.json({'data': []});
  server.answers['POST /orders/quote'] = (_) => FakeServer.json(quoteJson());
  await Get.putAsync<SessionService>(() => SessionService().init());
  Get.put(CartController());
  Get.put(ActiveOrdersService());
  Get.put(AddressBook());
  Get.put(InboxService());
  Get.put(FavouritesService());
  await AddressBook.to.ready;
  return server;
}

Future<void> stopApp() async {
  Get.reset();
  ApiService.testClient = null;
}

final testRestaurant = RestaurantModel.fromJson(
    {'id': 'r1', 'name': 'Pizza Club', 'is_open': true});

MenuItemModel sizedPizza() => MenuItemModel.fromJson({
      'id': 'i1',
      'name': 'Pizza',
      'price': 500,
      'price_is_from': true,
      'is_available': true,
      'tags': [
        {'id': 't1', 'slug': 'spicy', 'name': 'Spicy', 'kind': 'diet'}
      ],
      'variants': [
        {'id': 'v1', 'name': 'Small', 'price': 500, 'is_available': true},
        {'id': 'v2', 'name': 'Large', 'price': 900, 'is_available': true},
      ],
      'option_groups': [
        {
          'id': 'g1',
          'name': 'Extras',
          'min_select': 0,
          'max_select': null,
          'picks': 1,
          'options': [
            {'id': '41', 'name': 'Cheese', 'price_delta': 50}
          ],
        }
      ],
    });
