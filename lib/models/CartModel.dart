import 'MenuModel.dart';

/// What was picked for one round of one option group on a cart item
/// (e.g. "cold drink 2" -> [Sprite]).
class SelectedOptionRound {
  final MenuOptionGroupModel group;
  final int roundIndex;
  final List<MenuOptionModel> options;

  const SelectedOptionRound({
    required this.group,
    required this.roundIndex,
    required this.options,
  });

  double get priceDelta => options.fold(0.0, (s, o) => s + o.priceDelta);

  String get label => group.roundLabel(roundIndex);
  String get optionNames => options.map((o) => o.name).join(', ');
}

class CartItem {
  final MenuItemModel item;

  /// The chosen size, for a dish sold in sizes.
  final MenuVariantModel? variant;
  int quantity;
  String? note;
  final List<SelectedOptionRound> selections;

  CartItem({
    required this.item,
    this.variant,
    this.quantity = 1,
    this.note,
    List<SelectedOptionRound>? selections,
  }) : selections = selections ?? const [];

  // No price getters here on purpose: a cart line's price is the quote's
  // `lines[].line_total` (CartController.lineTotalFor), never app maths.

  String get optionsSummary => [
        if (variant != null) variant!.name,
        ...selections.map((s) => '${s.label}: ${s.optionNames}'),
      ].join(' · ');

  /// Two cart lines for the same menu item are only mergeable when their
  /// customizations are identical — otherwise "kabab box w/ coke" and
  /// "kabab box w/ sprite" would wrongly collapse into one line.
  String get customizationSignature {
    final parts = selections.map((s) {
      final ids = s.options.map((o) => o.id).toList()..sort();
      return '${s.group.id}#${s.roundIndex}:${ids.join(',')}';
    }).toList()
      ..sort();
    return [variant?.id ?? '', ...parts].join('|');
  }
}
