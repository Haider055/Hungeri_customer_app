import '../utils/app_constants.dart';
import '../utils/format.dart';
// Money fields (price, price_delta, compare_at_price) are used exactly as the
// API sends them, as doubles.
int _toInt(dynamic v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse(v?.toString() ?? '') ?? 0;
}


// Menu images may arrive under different keys, as a list, as a nested object,
// or as a relative path — normalise to an absolute URL (or null).
String? _imageFrom(Map<String, dynamic> j) {
  dynamic v;
  for (final k in const [
    'image_url', 'image', 'photo_url', 'photo', 'thumbnail_url',
    'thumbnail', 'picture', 'images', 'media',
  ]) {
    if (j[k] != null) {
      v = j[k];
      break;
    }
  }
  if (v is List && v.isNotEmpty) v = v.first;
  if (v is Map) v = v['url'] ?? v['image_url'] ?? v['path'] ?? v['src'];
  final s = v?.toString().trim() ?? '';
  if (s.isEmpty) return null;
  if (s.startsWith('http')) return s;
  final origin = Uri.parse(AppConstants.baseUrl).origin;
  if (s.startsWith('//')) return 'https:$s';
  if (s.startsWith('/')) return '$origin$s';
  return '$origin/storage/$s';
}

List<String> _toStringList(dynamic v) =>
    (v as List?)?.map((e) => e.toString()).toList() ?? const [];

/// Tags come as objects ({id, slug, name, kind}); older menus sent plain text.
List<String> _tagNames(dynamic v) => ((v as List?) ?? const [])
    .map((t) => (t is Map ? t['name'] : t)?.toString() ?? '')
    .where((t) => t.isNotEmpty)
    .toList();

/// A size the dish is sold in. Its price replaces the dish's own price, and
/// its [id] goes back as `variant` on the quote and the order.
class MenuVariantModel {
  final String id;
  final String name;
  final double price;
  final double? compareAtPrice;
  final bool isAvailable;
  final String? availabilityNote;

  const MenuVariantModel({
    required this.id,
    required this.name,
    required this.price,
    this.compareAtPrice,
    this.isAvailable = true,
    this.availabilityNote,
  });

  factory MenuVariantModel.fromJson(Map<String, dynamic> j) => MenuVariantModel(
        id: j['id']?.toString() ?? '',
        name: j['name']?.toString() ?? '',
        price: toMoney(j['price']),
        compareAtPrice: j['compare_at_price'] == null
            ? null
            : toMoney(j['compare_at_price']),
        isAvailable: j['is_available'] != false,
        availabilityNote: j['availability_note']?.toString(),
      );
}

class MenuOptionModel {
  final String id;
  final String name;
  final String? description;
  final String? imageUrl;
  final double priceDelta;
  final bool isPopular;

  const MenuOptionModel({
    required this.id,
    required this.name,
    this.description,
    this.imageUrl,
    required this.priceDelta,
    required this.isPopular,
  });

  factory MenuOptionModel.fromJson(Map<String, dynamic> j) {
    return MenuOptionModel(
      id: j['id']?.toString() ?? '',
      name: j['name']?.toString() ?? '',
      description: j['description']?.toString(),
      imageUrl: _imageFrom(j),
      priceDelta: toMoney(j['price_delta']),
      isPopular: j['is_popular'] == true,
    );
  }

  double get priceDeltaValue => priceDelta;
  String get priceDeltaDisplay =>
      priceDelta == 0 ? '' : '+Rs ${fmtMoney(priceDeltaValue)}';
}

/// A choosable group of add-ons/variants on a menu item (e.g. "cold drink").
///
/// `picks` + `pickLabels` describe repeated selection rounds sharing the
/// same option list and min/max rule — e.g. "cold drink" with picks: 3 and
/// pickLabels: ["cold drink 1", "cold drink 2", "cold drink 3"] means the
/// customer fills 3 separate rounds, each choosing exactly `minSelect`..
/// `maxSelect` options from `options`. A group with picks <= 1 is a single
/// round with no round label.
class MenuOptionGroupModel {
  final String id;
  final String name;
  final String? description;
  final bool isRequired;
  final int minSelect;
  final int maxSelect;

  /// [maxSelect] when the group sets no upper limit.
  static const int unlimited = 1 << 30;
  final String? rule;
  final int picks;
  final List<String> pickLabels;
  final List<MenuOptionModel> options;

  const MenuOptionGroupModel({
    required this.id,
    required this.name,
    this.description,
    required this.isRequired,
    required this.minSelect,
    required this.maxSelect,
    this.rule,
    required this.picks,
    required this.pickLabels,
    required this.options,
  });

  factory MenuOptionGroupModel.fromJson(Map<String, dynamic> j) {
    final picks = _toInt(j['picks']).clamp(1, 1 << 30);
    return MenuOptionGroupModel(
      id: j['id']?.toString() ?? '',
      name: j['name']?.toString() ?? '',
      description: j['description']?.toString(),
      isRequired: j['is_required'] == true,
      minSelect: _toInt(j['min_select']).clamp(0, 1 << 30),
      // Null means no upper limit.
      maxSelect: j['max_select'] == null
          ? unlimited
          : _toInt(j['max_select']).clamp(1, unlimited),
      rule: j['rule']?.toString(),
      picks: picks,
      pickLabels: _toStringList(j['pick_labels']),
      options: ((j['options'] as List?) ?? [])
          .map((o) => MenuOptionModel.fromJson(o as Map<String, dynamic>))
          .toList(),
    );
  }

  bool get isSingleChoice => maxSelect == 1;

  // Some vendor menu data sets min_select higher than the number of options
  // actually offered (e.g. "choose 3" from only 2 items), which would make
  // a required group impossible to ever satisfy. Cap the enforced minimum
  // at what's actually selectable so "Add" isn't permanently blocked.
  int get effectiveMinSelect =>
      minSelect > options.length ? options.length : minSelect;

  /// Label for round [round] (0-based); falls back to the group name when
  /// there's only one round, or "<name> N" when pickLabels are missing.
  String roundLabel(int round) {
    if (picks <= 1) return name;
    if (round < pickLabels.length) return pickLabels[round];
    return '$name ${round + 1}';
  }
}

class MenuItemModel {
  final String id;
  final String name;
  final String? description;
  final String? imageUrl;
  final double price;
  final bool priceIsFrom;
  final double? compareAtPrice;
  final bool isAvailable;
  final String? availabilityNote;
  final bool isVegetarian;
  final bool isSpicy;
  final bool isFeatured;
  final bool isAddon;
  final int? calories;
  final List<String> allergens;
  final List<String> tags;
  final List<MenuOptionGroupModel> optionGroups;

  /// The sizes it is sold in; empty for a dish with one price.
  final List<MenuVariantModel> variants;

  /// False outside the dish's (or its section's) serving hours.
  final bool isServedNow;
  final String? availableFrom;
  final String? availableUntil;

  const MenuItemModel({
    required this.id,
    required this.name,
    this.description,
    this.imageUrl,
    required this.price,
    this.priceIsFrom = false,
    this.compareAtPrice,
    required this.isAvailable,
    this.availabilityNote,
    this.isVegetarian = false,
    this.isSpicy = false,
    required this.isFeatured,
    this.isAddon = false,
    this.calories,
    this.allergens = const [],
    this.tags = const [],
    this.optionGroups = const [],
    this.variants = const [],
    this.isServedNow = true,
    this.availableFrom,
    this.availableUntil,
  });

  factory MenuItemModel.fromJson(Map<String, dynamic> j) {
    return MenuItemModel(
      id: j['id']?.toString() ?? '',
      name: j['name']?.toString() ?? '',
      description: j['description']?.toString(),
      imageUrl: _imageFrom(j),
      price: toMoney(j['price']),
      priceIsFrom: j['price_is_from'] == true,
      compareAtPrice:
          j['compare_at_price'] == null ? null : toMoney(j['compare_at_price']),
      isAvailable: j['is_available'] != false,
      availabilityNote: j['availability_note']?.toString(),
      isVegetarian: j['is_vegetarian'] == true,
      isSpicy: j['is_spicy'] == true,
      isFeatured: j['is_featured'] == true,
      isAddon: j['is_addon'] == true,
      calories: j['calories'] == null ? null : _toInt(j['calories']),
      allergens: _toStringList(j['allergens']),
      tags: _tagNames(j['tags']),
      optionGroups: ((j['option_groups'] as List?) ?? [])
          .map((g) => MenuOptionGroupModel.fromJson(g as Map<String, dynamic>))
          .toList(),
      variants: ((j['variants'] as List?) ?? const [])
          .whereType<Map>()
          .map((v) => MenuVariantModel.fromJson(v.cast<String, dynamic>()))
          .toList(),
      isServedNow: j['is_served_now'] != false,
      availableFrom: j['available_from']?.toString(),
      availableUntil: j['available_until']?.toString(),
    );
  }

  double get priceValue => price;
  double? get compareAtPriceValue => compareAtPrice;
  bool get hasDiscount =>
      compareAtPriceValue != null && compareAtPriceValue! > priceValue;
  String get priceDisplay =>
      '${priceIsFrom ? 'From ' : ''}Rs ${fmtMoney(priceValue)}';

  bool get hasSizes => variants.isNotEmpty;

  /// On sale and inside its serving hours.
  bool get canOrderNow => isAvailable && isServedNow;

  /// Why it can't be ordered now, or null when it can.
  String? get unavailableReason {
    if (!isAvailable) return availabilityNote ?? 'Sold out';
    if (isServedNow) return null;
    return availableFrom != null && availableUntil != null
        ? 'Served $availableFrom–$availableUntil'
        : 'Not served at this time';
  }

  bool get hasOptions => optionGroups.isNotEmpty;
  bool get hasRequiredOptions => optionGroups.any((g) => g.isRequired);
}

class MenuCategoryModel {
  final String id;
  final String name;
  final String? description;
  final String? servedFrom;
  final String? servedUntil;
  final bool isActive;
  final List<MenuItemModel> items;

  const MenuCategoryModel({
    required this.id,
    required this.name,
    this.description,
    this.servedFrom,
    this.servedUntil,
    this.isActive = true,
    required this.items,
  });

  factory MenuCategoryModel.fromJson(Map<String, dynamic> j) {
    return MenuCategoryModel(
      id: j['id']?.toString() ?? '',
      name: j['name']?.toString() ?? '',
      description: j['description']?.toString(),
      servedFrom: j['served_from']?.toString(),
      servedUntil: j['served_until']?.toString(),
      isActive: j['is_active'] != false,
      items: ((j['items'] as List?) ?? [])
          .map((i) => MenuItemModel.fromJson(i as Map<String, dynamic>))
          .toList(),
    );
  }
}
