import 'package:devstine_customer/controllers/AccountSettingsController.dart';
import 'package:devstine_customer/controllers/AuthController.dart';
import 'package:devstine_customer/controllers/CheckoutController.dart';
import 'package:devstine_customer/controllers/NotificationsController.dart';
import 'package:devstine_customer/controllers/CartController.dart';
import 'package:devstine_customer/models/SavedAddress.dart';
import 'package:devstine_customer/services/active_orders_service.dart';
import 'package:devstine_customer/services/address_book.dart';
import 'package:devstine_customer/services/inbox_service.dart';
import 'package:devstine_customer/services/phone_otp_service.dart';
import 'package:devstine_customer/services/session_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'support.dart';

class FakeOtp extends PhoneOtpService {
  final List<String> texted = [];
  @override
  Future<String?> sendCode(String phone,
      {required void Function(String) onConfirmed}) async {
    texted.add(phone);
    return null;
  }

  @override
  Future<String> idTokenFor(String code) async => 'token-for-$code';
}

Map<String, dynamic> home({bool isDefault = true, String id = 'a1'}) => {
      'id': id,
      'label': 'home',
      'address_line': 'Street 4',
      'building': 'Flat 2',
      'one_line': 'Flat 2, Street 4',
      'latitude': 32.08,
      'longitude': 72.68,
      'is_default': isDefault,
    };

const pin =
    SavedAddress(addressLine: 'Street 4', latitude: 32.08, longitude: 72.68);

Widget blank() => GetMaterialApp(
      initialRoute: '/home',
      getPages: [
        for (final r in ['/home', '/login', '/otp', '/phone', '/name'])
          GetPage(name: r, page: () => Scaffold(body: Text(r))),
      ],
    );

void main() {
  tearDown(stopApp);

  group('addresses', () {
    testWidgets('an order to a saved address sends its id', (t) async {
      final server = await startApp();
      server.answers['GET /addresses'] = (_) => FakeServer.json({
            'data': [home()]
          });
      server.answers['POST /orders'] = (_) => FakeServer.json({
            'data': {'id': 'o1', 'status': 'pending'}
          }, 201);
      await AddressBook.to.load();
      expect(AddressBook.to.current.value?.id, 'a1',
          reason: 'the default is used when nothing was picked');

      await t.pumpWidget(blank());
      await CartController.to.addItem(sizedPizza(), testRestaurant);
      final checkout = Get.put(CheckoutController());
      await t.pump(const Duration(seconds: 2));
      await checkout.placeOrder();
      await t.pump(const Duration(seconds: 1));

      final body = server.to('POST', '/orders').single.body;
      expect(body['address_id'], 'a1');
      expect(body.containsKey('address'), isFalse);
      await ActiveOrdersService.to.clear();
      await t.pumpAndSettle(const Duration(seconds: 7));
    });

    test('a guest\'s addresses move to the account at sign-in', () async {
      final server = await startApp(guest: true, prefs: {
        'saved_addresses':
            '[{"label":"Home","address":"Street 4","city":"Sargodha",'
                '"lat":32.08,"lng":72.68,"isDefault":true}]',
      });
      final book = AddressBook.to;
      expect(book.addresses.single.title, 'Home');
      await book.save(const SavedAddress(
          label: 'work', addressLine: 'Mall', latitude: 32.1, longitude: 72.7));
      await book.choose(book.addresses.first);

      final saved = <Map<String, dynamic>>[];
      server.answers['POST /addresses'] = (s) {
        saved.add({...s.body, 'id': 'a${saved.length + 1}'});
        return FakeServer.json({'data': saved.last}, 201);
      };
      server.answers['GET /addresses'] =
          (_) => FakeServer.json({'data': saved});
      SessionService.to.isLoggedIn.value = true;
      await Future.delayed(const Duration(milliseconds: 50));

      expect(saved.map((a) => a['address_line']), ['Street 4', 'Mall']);
      expect(book.current.value?.id, 'a1');
      await book.load();
      expect(saved, hasLength(2), reason: 'moved once only');
    });

    test('signing out keeps the place but not the account\'s id', () async {
      final server = await startApp();
      server.answers['GET /addresses'] = (_) => FakeServer.json({
            'data': [home()]
          });
      final book = AddressBook.to;
      await book.load();
      SessionService.to.isLoggedIn.value = false;
      await Future.delayed(const Duration(milliseconds: 20));
      expect(book.addresses, isEmpty);
      expect(book.current.value?.id, isNull);
      expect(book.current.value?.addressLine, 'Street 4');
    });
  });

  group('sign-in', () {
    Map<String, dynamic> signedIn() => {
          'data': {
            'token': '2|new',
            'profile_complete': true,
            'user': {'id': 'u1', 'first_name': 'Ayesha'}
          }
        };

    testWidgets('no code while the server has them paused', (t) async {
      final server = await startApp(guest: true);
      final otp = PhoneOtpService.instance = FakeOtp();
      server.answers['POST /auth/phone/otp-claim'] = (_) => FakeServer.json({
            'data': {'otp_required': false, 'phone': '+923001234567'}
          });
      server.answers['POST /auth/phone/verify'] =
          (_) => FakeServer.json(signedIn());
      await t.pumpWidget(blank());
      final auth = Get.put(AuthController());
      auth.phoneCtrl.text = '0300 1234567';
      await auth.sendCode();
      await t.pumpAndSettle(const Duration(seconds: 7));

      expect(otp.texted, isEmpty);
      expect(server.to('POST', '/auth/phone/verify').single.body['phone'],
          '+923001234567');
      expect(SessionService.to.isLoggedIn.value, isTrue);
    });

    testWidgets('the typed code signs in when codes are on', (t) async {
      final server = await startApp(guest: true);
      final otp = PhoneOtpService.instance = FakeOtp();
      server.answers['POST /auth/phone/otp-claim'] = (_) => FakeServer.json({
            'data': {'otp_required': true, 'phone': '+923001234567'}
          });
      server.answers['POST /auth/phone/verify'] =
          (_) => FakeServer.json(signedIn());
      await t.pumpWidget(blank());
      final auth = Get.put(AuthController());
      auth.phoneCtrl.text = '0300 1234567';
      await auth.sendCode();
      await t.pumpAndSettle();
      expect(otp.texted, ['+923001234567']);
      expect(Get.currentRoute, '/otp');
      expect(server.to('POST', '/auth/phone/verify'), isEmpty);

      auth.codeCtrl.text = '123456';
      await auth.verifyCode();
      await t.pumpAndSettle(const Duration(seconds: 7));
      final body = server.to('POST', '/auth/phone/verify').single.body;
      expect(body['firebase_id_token'], 'token-for-123456');
      expect(body.containsKey('phone'), isFalse);
    });
  });

  test('opening a notification marks it read', () async {
    final server = await startApp();
    server.answers['GET /notifications'] = (_) => FakeServer.json({
          'data': [
            {
              'id': 'n1',
              'type': 'OrderStatusChanged',
              'data': {'title': 'On its way', 'status': 'picked_up'},
              'read_at': null,
              'created_at': '2027-01-01T10:00:00Z'
            }
          ],
          'meta': {'current_page': 1, 'last_page': 1, 'unread': 1}
        });
    server.answers['POST /notifications/n1/read'] =
        (_) => FakeServer.json({'data': {}});
    final c = Get.put(NotificationsController());
    await c.fetch();
    expect(InboxService.to.unread.value, 1);
    c.open(c.notifications.single);
    await Future.delayed(Duration.zero);
    expect(c.notifications.single.isRead, isTrue);
    expect(InboxService.to.unread.value, 0);
    expect(server.to('POST', '/notifications/n1/read'), hasLength(1));
  });

  testWidgets('a refused account deletion keeps the customer signed in',
      (t) async {
    final server = await startApp();
    await t.pumpWidget(blank());
    final c = Get.put(AccountSettingsController());

    Future<void> delete() async {
      c.deleteAccount();
      await t.pumpAndSettle();
      await t.tap(find.text('Delete account'));
      await t.pumpAndSettle(const Duration(seconds: 7));
    }

    server.answers['DELETE /auth/me'] = (_) =>
        FakeServer.json({'message': 'You have an order in progress.'}, 422);
    await delete();
    expect(SessionService.to.isLoggedIn.value, isTrue);

    server.answers['DELETE /auth/me'] =
        (_) => FakeServer.json({'message': 'Your account has been deleted.'});
    await delete();
    expect(SessionService.to.isLoggedIn.value, isFalse);
  });
}
