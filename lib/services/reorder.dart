import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../Repositories/OrderRepository.dart';
import '../Repositories/RestaurantRepository.dart';
import '../controllers/CartController.dart';
import '../controllers/MainController.dart';
import '../models/CartModel.dart';
import '../models/MenuModel.dart';
import 'ApiService.dart';
import 'address_book.dart';

/// Puts an old order's dishes in the cart again and opens it.
///
/// GET /orders/{id}/reorder checks each dish against today's menu. The cart
/// then asks for its own price, so the price in that answer isn't used.
Future<void> reorder(String orderId) async {
  try {
    final data = await OrderRepository().reorder(orderId);
    final lines = (data['items'] as List? ?? const []).whereType<Map>();
    final missing = (data['skipped'] as List? ?? const [])
        .whereType<Map>()
        .map((s) => s['reason']?.toString() ?? '${s['name']}')
        .toList();

    var added = 0;
    if (lines.isNotEmpty) {
      final place = AddressBook.to.current.value;
      final (restaurant, menu) = await RestaurantRepository().getWithMenu(
          data['restaurant']['id'].toString(),
          lat: place?.latitude,
          lng: place?.longitude);
      final dishes = {
        for (final section in menu)
          for (final item in section.items) item.id: item
      };
      final cart = CartController.to;
      for (final line in lines) {
        final item = dishes[line['item']];
        final size = item?.variants
            .firstWhereOrNull((v) => v.id == line['variant']?.toString());
        if (item == null || (item.hasSizes && size == null)) {
          missing.add(item == null
              ? 'A dish is no longer on the menu.'
              : 'Choose a size for ${item.name}.');
          continue;
        }
        // Answers false when the customer keeps the cart they have.
        final ok = await cart.addItem(item, restaurant,
            quantity: int.tryParse('${line['quantity']}') ?? 1,
            note: line['notes']?.toString(),
            variant: size,
            selections: optionsFrom(
                item, (line['modifiers'] as List?) ?? const []));
        if (!ok) return;
        added++;
      }
    }

    if (added > 0) {
      CartController.to.setType(
          data['type'] == 'pickup' ? 'pickup' : 'delivery');
      MainController.openTab(MainController.cart);
    }
    final problem = data['problem'];
    if (missing.isEmpty && added == 0 && problem is Map) {
      missing.add('${problem['message']}');
    }
    if (missing.isNotEmpty || added == 0) {
      await Get.dialog(AlertDialog(
        title: Text(added > 0
            ? 'Some dishes were left out'
            : 'We couldn\'t order this again'),
        content: Text(missing.isNotEmpty
            ? missing.join('\n')
            : 'None of these dishes can be ordered right now.'),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('OK')),
        ],
      ));
    }
  } on ApiException catch (e) {
    Get.snackbar('We couldn\'t order this again', e.message,
        snackPosition: SnackPosition.BOTTOM);
  }
}

/// Sorts a flat list of chosen option ids back into the dish's groups and
/// rounds ("cold drink 1", "cold drink 2").
List<SelectedOptionRound> optionsFrom(MenuItemModel item, List<dynamic> ids) {
  final left = ids.map((i) => i.toString()).toList();
  final result = <SelectedOptionRound>[];
  for (final group in item.optionGroups) {
    final chosen = <MenuOptionModel>[];
    left.removeWhere((id) {
      final option = group.options.firstWhereOrNull((o) => o.id == id);
      if (option == null) return false;
      chosen.add(option);
      return true;
    });
    for (var round = 0; round < group.picks && chosen.isNotEmpty; round++) {
      // Leave enough for the rounds still to fill, and never the same
      // option twice in one.
      final later = (group.picks - round - 1) * group.effectiveMinSelect;
      final options = <MenuOptionModel>[];
      for (final o in chosen.toList()) {
        if (options.length >= group.maxSelect) break;
        if (options.isNotEmpty && chosen.length <= later) break;
        if (options.contains(o)) continue;
        options.add(o);
        chosen.remove(o);
      }
      result.add(SelectedOptionRound(
          group: group, roundIndex: round, options: options));
    }
  }
  return result;
}
