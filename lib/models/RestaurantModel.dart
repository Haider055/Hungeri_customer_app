import '../utils/format.dart';
import 'package:flutter/material.dart';

class RestaurantModel {
  final String id;
  final String name;
  final String? description;
  final String? logoUrl;
  final String? coverUrl;
  final String? phone;
  final String? addressLine;
  final String city;
  final String? latitude;
  final String? longitude;
  final double deliveryFee;
  final double platformFee;
  final double minOrderAmount;
  final int estimatedPrepTime;
  final bool isActive;
  final bool isApproved;
  final String? openingTime;
  final String? closingTime;
  final String rating;
  final int reviewsCount;
  final List<String> cuisines;
  // Short labels of running deals, e.g. "Rs 150 off".
  final List<String> dealBadges;
  final List<RestaurantDeal> deals;

  /// Why it's closed, in words, when it is.
  final String? closedReason;

  /// Hearted by the signed-in customer.
  final bool isFavourite;

  /// Delivery estimate in minutes, once the customer's place is known.
  final int? deliveryMin;
  final int? deliveryMax;
  final double? distanceKm;

  /// Null until the customer's place is known.
  final bool? deliversToYou;

  /// Dishes that matched a search (GET /restaurants?q=); empty otherwise.
  final List<MatchingDish> matchingDishes;

  const RestaurantModel({
    required this.id,
    required this.name,
    this.description,
    this.logoUrl,
    this.coverUrl,
    this.phone,
    this.addressLine,
    required this.city,
    this.latitude,
    this.longitude,
    required this.deliveryFee,
    required this.platformFee,
    required this.minOrderAmount,
    required this.estimatedPrepTime,
    required this.isActive,
    required this.isApproved,
    this.openingTime,
    this.closingTime,
    required this.rating,
    required this.reviewsCount,
    this.cuisines = const [],
    this.dealBadges = const [],
    this.deals = const [],
    this.closedReason,
    this.isFavourite = false,
    this.deliveryMin,
    this.deliveryMax,
    this.distanceKm,
    this.deliversToYou,
    this.matchingDishes = const [],
  });

  // Accepts both the flat customer-app shape (delivery_fee, city, rating: "4.5", …)
  // and the nested admin API shape (fees: {…}, address: {…}, rating: {average, count}).
  factory RestaurantModel.fromJson(Map<String, dynamic> j) {
    final address = j['address'] is Map ? j['address'] as Map : null;
    final fees = j['fees'] is Map ? j['fees'] as Map : null;
    final minutes =
        j['delivery_minutes'] is Map ? j['delivery_minutes'] as Map : null;
    final ratingMap = j['rating'] is Map ? j['rating'] as Map : null;
    final cuisines = (j['cuisines'] as List?)
            ?.map((c) => c.toString())
            .where((c) => c.trim().isNotEmpty)
            .toList() ??
        const [];

    String? addressLine;
    if (address != null) {
      final parts = [address['line1'], address['line2']]
          .where((p) => p != null && p.toString().trim().isNotEmpty)
          .map((p) => p.toString())
          .toList();
      addressLine = parts.isEmpty ? null : parts.join(', ');
    } else {
      addressLine = (j['address_line'] ?? j['area'])?.toString();
    }

    return RestaurantModel(
      id: j['id']?.toString() ?? '',
      name: j['name']?.toString() ?? '',
      description: cuisines.isNotEmpty
          ? cuisines.join(' · ')
          : j['description']?.toString(),
      logoUrl: j['logo_url']?.toString(),
      coverUrl: j['cover_url']?.toString(),
      phone: j['phone']?.toString(),
      addressLine: addressLine,
      city: (address != null ? address['city'] : j['city'])?.toString() ?? '',
      latitude:
          (address != null ? address['latitude'] : j['latitude'])?.toString(),
      longitude:
          (address != null ? address['longitude'] : j['longitude'])?.toString(),
      deliveryFee:
          toMoney(fees != null ? fees['delivery_fee'] : j['delivery_fee']),
      platformFee: toMoney(fees != null
          ? fees['packaging_fee']
          : j['packaging_fee'] ?? j['platform_fee']),
      minOrderAmount: toMoney(fees != null
          ? fees['minimum_order']
          : j['minimum_order'] ?? j['min_order_amount']),
      estimatedPrepTime: _toInt(fees != null
          ? fees['preparation_minutes']
          : j['preparation_minutes'] ?? j['estimated_prep_time']),
      isActive: j.containsKey('is_open')
          ? j['is_open'] == true
          : (j['is_active'] == 1 || j['is_active'] == true),
      // The public /restaurants endpoints only ever return live restaurants
      // and carry no status field.
      isApproved: j.containsKey('status')
          ? j['status'] == 'live'
          : j.containsKey('is_approved')
              ? (j['is_approved'] == 1 || j['is_approved'] == true)
              : true,
      openingTime: j['opening_time']?.toString(),
      closingTime: j['closing_time']?.toString(),
      rating: (ratingMap != null ? ratingMap['average'] : j['rating'])
              ?.toString() ??
          '0.0',
      reviewsCount:
          _toInt(ratingMap != null ? ratingMap['count'] : j['reviews_count']),
      cuisines: cuisines,
      dealBadges: ((j['deals'] as List?) ?? const [])
          .whereType<Map>()
          .map((d) => (d['badge'] ?? d['name'])?.toString() ?? '')
          .where((b) => b.isNotEmpty)
          .toList(),
      deals: ((j['deals'] as List?) ?? const [])
          .whereType<Map>()
          .map((d) => RestaurantDeal.fromJson(d.cast<String, dynamic>()))
          .toList(),
      closedReason: j['closed_reason']?.toString(),
      isFavourite: j['is_favourite'] == true,
      deliveryMin: minutes == null ? null : _toInt(minutes['min']),
      deliveryMax: minutes == null ? null : _toInt(minutes['max']),
      distanceKm: double.tryParse('${j['distance_km']}'),
      deliversToYou: j['delivers_to_you'] is bool
          ? j['delivers_to_you'] as bool
          : null,
      matchingDishes: ((j['matching_dishes'] as List?) ?? const [])
          .whereType<Map>()
          .map((d) => MatchingDish.fromJson(d.cast<String, dynamic>()))
          .toList(),
    );
  }

  static int _toInt(dynamic v) {
    if (v is int) return v;
    return int.tryParse(v?.toString() ?? '0') ?? 0;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'logo_url': logoUrl,
        'cover_url': coverUrl,
        'phone': phone,
        'address_line': addressLine,
        'city': city,
        'latitude': latitude,
        'longitude': longitude,
        'delivery_fee': deliveryFee,
        'platform_fee': platformFee,
        'min_order_amount': minOrderAmount,
        'estimated_prep_time': estimatedPrepTime,
        'is_active': isActive,
        'is_approved': isApproved,
        'opening_time': openingTime,
        'closing_time': closingTime,
        'rating': rating,
        'reviews_count': reviewsCount,
      };

  // ── Helpers ──────────────────────────────────────────────
  // Fees are used exactly as the API sends them.
  double get deliveryFeeAmount => deliveryFee;
  double get platformFeeAmount => platformFee;
  double get ratingValue => double.tryParse(rating) ?? 0.0;
  double get minOrderValue => minOrderAmount;

  bool get isOpen {
    if (openingTime == null || closingTime == null) return isActive;
    final now = TimeOfDay.now();
    final opening = _parseTime(openingTime!);
    final closing = _parseTime(closingTime!);
    if (opening == null || closing == null) return isActive;
    final nowMins = now.hour * 60 + now.minute;
    final openMins = opening.hour * 60 + opening.minute;
    final closeMins = closing.hour * 60 + closing.minute;
    // Handle overnight hours e.g. 22:00 – 02:00
    if (closeMins < openMins) {
      return nowMins >= openMins || nowMins <= closeMins;
    }
    return nowMins >= openMins && nowMins <= closeMins;
  }

  TimeOfDay? _parseTime(String t) {
    try {
      final parts = t.split(':');
      return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
    } catch (_) {
      return null;
    }
  }

  bool servesCuisine(String name) {
    final n = name.trim().toLowerCase();
    return cuisines.any((c) => c.trim().toLowerCase() == n);
  }

  /// "27–37 min" to the customer's door, else the kitchen's own time.
  String get timeDisplay => deliveryMin != null && deliveryMax != null
      ? '$deliveryMin–$deliveryMax min'
      : '$estimatedPrepTime–${estimatedPrepTime + 15} min';

  String get displayRating =>
      ratingValue > 0 ? ratingValue.toStringAsFixed(1) : 'New';

  String get deliveryFeeDisplay => deliveryFeeAmount == 0
      ? 'Free delivery'
      : 'Rs ${fmtMoney(deliveryFeeAmount)}';

  @override
  String toString() => 'RestaurantModel(id: $id, name: $name)';
}

/// A running promotion. Without a [code] it applies by itself at checkout.
class RestaurantDeal {
  final String name;
  final String badge;
  final String? code;
  final double minOrder;

  const RestaurantDeal({
    required this.name,
    required this.badge,
    this.code,
    this.minOrder = 0,
  });

  factory RestaurantDeal.fromJson(Map<String, dynamic> j) {
    final code = j['code']?.toString().trim() ?? '';
    final name = j['name']?.toString() ?? '';
    return RestaurantDeal(
      name: name,
      badge: j['badge']?.toString() ?? name,
      code: code.isEmpty ? null : code,
      minOrder: toMoney(j['min_order_amount']),
    );
  }
}

/// A dish that matched a restaurant search, e.g. "kabab box".
class MatchingDish {
  final String id;
  final String name;
  final double price;
  final bool priceIsFrom;
  final String? imageUrl;
  final bool isAvailable;

  const MatchingDish({
    required this.id,
    required this.name,
    required this.price,
    this.priceIsFrom = false,
    this.imageUrl,
    this.isAvailable = true,
  });

  factory MatchingDish.fromJson(Map<String, dynamic> j) => MatchingDish(
        id: j['id']?.toString() ?? '',
        name: j['name']?.toString() ?? '',
        price: toMoney(j['price']),
        priceIsFrom: j['price_is_from'] == true,
        imageUrl: j['image_url']?.toString(),
        isAvailable: j['is_available'] != false,
      );

  /// Used exactly as the API sends it, like menu prices.
  String get priceDisplay =>
      '${priceIsFrom ? 'From ' : ''}Rs ${fmtMoney(price)}';
}
