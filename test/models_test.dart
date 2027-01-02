import 'package:devstine_customer/models/MenuModel.dart';
import 'package:devstine_customer/models/OrderModel.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

OrderModel _order(Map<String, dynamic> j) => OrderModel.fromJson({
      'id': 'o1',
      'restaurant': {'id': 'r1', 'name': 'Kolachi'},
      'type': 'delivery',
      'is_final': true,
      ...j,
    });

void main() {
  test('a failed delivery says so', () {
    final o = _order({
      'status': 'cancelled',
      'delivery_failed': true,
      'cancelled_by': 'platform',
      'cancellation_reason': 'Customer could not be reached',
    });
    expect(o.statusLabel, 'Delivery failed');
    expect(o.endedTitle, 'We could not deliver your order');
    expect(o.endedDetail, 'Customer could not be reached.');
    expect(o.isActive, isFalse);
  });

  test('an order the restaurant never answered says so', () {
    final o = _order({
      'status': 'cancelled',
      'cancelled_by': 'platform',
      'cancellation_reason': 'Restaurant did not respond',
    });
    expect(o.endedTitle, 'Kolachi did not answer in time');
    expect(o.endedDetail, contains('nothing to pay'));
  });

  test('declined and own cancellations read differently', () {
    expect(_order({'status': 'rejected'}).endedTitle,
        'Kolachi could not take your order');
    final mine = _order({'status': 'cancelled', 'cancelled_by': 'customer'});
    expect(mine.endedTitle, 'You cancelled this order');
    expect(mine.endedDetail, isNull);
  });

  test('pickup orders are collected, not delivered', () {
    expect(_order({'type': 'pickup', 'status': 'ready'}).statusLabel,
        'Ready to collect');
    expect(_order({'type': 'pickup', 'status': 'delivered'}).statusLabel,
        'Collected');
  });

  test('a rider.location event moves the rider and keeps the rest', () {
    final o = _order({
      'status': 'picked_up',
      'is_final': false,
      'rider': {'name': 'Bilal', 'phone': '+92301', 'location': null},
    });
    final moved = o.withRider(o.rider!.movedTo({
      'latitude': 24.86,
      'longitude': 67,
      'heading_to': 'customer',
      'distance_km': 3.42,
      'eta_minutes': 11,
    }));
    expect(moved.rider!.hasLocation, isTrue);
    expect(moved.rider!.phone, '+92301');
    expect(moved.rider!.progressText,
        'On the way to you · 3.4 km · about 11 min');
    expect(moved.restaurantName, 'Kolachi');
  });

  test('menu reads sizes, tag names and unlimited groups', () {
    final i = sizedPizza();
    expect(i.variants.map((v) => v.price), [500, 900]);
    expect(i.tags, ['Spicy']);
    expect(i.optionGroups.single.maxSelect, MenuOptionGroupModel.unlimited);
  });

  test('a dish outside its hours cannot be ordered', () {
    final i = MenuItemModel.fromJson({
      'id': 'i',
      'name': 'Halwa puri',
      'is_available': true,
      'is_served_now': false,
      'available_from': '07:00',
      'available_until': '11:00',
    });
    expect(i.canOrderNow, isFalse);
    expect(i.unavailableReason, 'Served 07:00–11:00');
  });
}
