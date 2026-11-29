// lib/services/mock_service.dart
//
// Toggle mock on/off:
//   const bool useMock = true;   ← no backend needed
//   const bool useMock = false;  ← uses real API

const bool useMock = true;

class MockService {
  MockService._();
  static final MockService instance = MockService._();

  Future<void> _delay([int ms = 600]) =>
      Future.delayed(Duration(milliseconds: ms));

  // ── RESTAURANTS ───────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getRestaurants() async {
    await _delay();
    return _mockRestaurants;
  }

  Future<Map<String, dynamic>> getRestaurant(int id) async {
    await _delay(300);
    return _mockRestaurants.firstWhere(
      (r) => r['id'] == id,
      orElse: () => _mockRestaurants.first,
    );
  }

  Future<List<Map<String, dynamic>>> getMenu(int restaurantId) async {
    await _delay(500);
    return _mockMenuByRestaurant[restaurantId] ?? _mockMenuByRestaurant[1]!;
  }

  // ── ORDERS ────────────────────────────────────────────────

  Future<Map<String, dynamic>> placeOrder(Map<String, dynamic> payload) async {
    await _delay(1000);

    // Build order items from payload
    final payloadItems = payload['items'] as List;
    final orderItems = payloadItems.map((i) {
      // Find the menu item from our mock data
      Map<String, dynamic>? found;
      for (final cats in _mockMenuByRestaurant.values) {
        for (final cat in cats) {
          for (final item in (cat['items'] as List)) {
            if (item['id'] == i['menu_item_id']) {
              found = Map<String, dynamic>.from(item);
              break;
            }
          }
        }
      }
      final price = double.parse((found?['price'] ?? '300').toString());
      final qty = i['quantity'] as int;
      return {
        'id': _nextId++,
        'order_id': 101,
        'menu_item_id': i['menu_item_id'],
        'name': found?['name'] ?? 'Item',
        'price': price.toStringAsFixed(2),
        'quantity': qty,
        'line_total': (price * qty).toStringAsFixed(2),
        'special_note': i['special_note'],
      };
    }).toList();

    // Calculate subtotal
    final subtotal = orderItems.fold<double>(
      0,
      (s, i) => s + double.parse(i['line_total'].toString()),
    );

    final restaurant = _mockRestaurants.firstWhere(
      (r) => r['id'] == payload['restaurant_id'],
      orElse: () => _mockRestaurants.first,
    );

    final deliveryFee = double.parse(restaurant['delivery_fee'].toString());

    return {
      'id': 101,
      'order_number':
          'ORD-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
      'customer_id': 1,
      'restaurant_id': payload['restaurant_id'],
      'rider_id': null,
      'delivery_address': payload['delivery_address'],
      'delivery_city': payload['delivery_city'] ?? 'Karachi',
      'delivery_latitude': payload['delivery_latitude'] ?? '24.9217',
      'delivery_longitude': payload['delivery_longitude'] ?? '67.0878',
      'subtotal': subtotal.toStringAsFixed(2),
      'delivery_fee': deliveryFee.toStringAsFixed(2),
      'platform_fee': '20.00',
      'rider_payout': (deliveryFee - 20).toStringAsFixed(2),
      'total_amount': (subtotal + deliveryFee).toStringAsFixed(2),
      'status': 'pending',
      'payment_method': 'cod',
      'payment_status': 'pending',
      'accepted_at': null,
      'ready_at': null,
      'dispatched_at': null,
      'delivered_at': null,
      'cancelled_at': null,
      'cancellation_reason': null,
      'special_instructions': payload['special_instructions'],
      'estimated_delivery_time': 45,
      'created_at': DateTime.now().toIso8601String(),
      'restaurant': restaurant,
      'items': orderItems,
    };
  }

  Future<List<Map<String, dynamic>>> getOrders() async {
    await _delay();
    return _mockOrders;
  }

  Future<Map<String, dynamic>> getOrder(int id) async {
    await _delay(400);
    return _mockOrders.firstWhere(
      (o) => o['id'] == id,
      orElse: () => _mockOrders.first,
    );
  }

  // ── ADDRESSES ─────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getAddresses() async {
    await _delay(400);
    return _mockAddresses;
  }

  Future<Map<String, dynamic>> addAddress(Map<String, dynamic> payload) async {
    await _delay(600);
    final newAddr = {
      'id': _mockAddresses.length + 10,
      'user_id': 1,
      'label': payload['label'],
      'address_line': payload['address_line'],
      'city': payload['city'],
      'latitude': payload['latitude'].toString(),
      'longitude': payload['longitude'].toString(),
      'is_default': payload['is_default'],
    };
    _mockAddresses.add(newAddr);
    return newAddr;
  }

  // ── NOTIFICATIONS ─────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getNotifications() async {
    await _delay(400);
    return _mockNotifications;
  }

  int _nextId = 200;
}

// ═══════════════════════════════════════════════════════════
// MOCK DATA
// ═══════════════════════════════════════════════════════════

final _mockRestaurants = [
  {
    'id': 1,
    'name': 'Burger Barn',
    'description': 'Smash burgers, crispy fries and thick milkshakes',
    'logo_url': null,
    'cover_url': null,
    'phone': '03001112222',
    'address_line': 'Shop 5, Block 10, Gulshan-e-Iqbal',
    'city': 'Karachi',
    'latitude': '24.9217',
    'longitude': '67.0878',
    'delivery_fee': '180.00',
    'platform_fee': '20.00',
    'min_order_amount': '0.00',
    'estimated_prep_time': 25,
    'is_active': true,
    'is_approved': true,
    'opening_time': '10:00:00',
    'closing_time': '23:00:00',
    'rating': '4.5',
    'reviews_count': 128,
  },
  {
    'id': 2,
    'name': 'Pizza Palace',
    'description': 'Wood-fired pizzas with fresh toppings',
    'logo_url': null,
    'cover_url': null,
    'phone': '03003334444',
    'address_line': '23 Tariq Road, PECHS',
    'city': 'Karachi',
    'latitude': '24.8697',
    'longitude': '67.0601',
    'delivery_fee': '150.00',
    'platform_fee': '20.00',
    'min_order_amount': '500.00',
    'estimated_prep_time': 35,
    'is_active': true,
    'is_approved': true,
    'opening_time': '11:00:00',
    'closing_time': '01:00:00',
    'rating': '4.2',
    'reviews_count': 87,
  },
  {
    'id': 3,
    'name': 'Biryani House',
    'description': 'Authentic Karachi-style dum biryani',
    'logo_url': null,
    'cover_url': null,
    'phone': '03005556666',
    'address_line': 'Burns Road, Saddar',
    'city': 'Karachi',
    'latitude': '24.8554',
    'longitude': '67.0148',
    'delivery_fee': '120.00',
    'platform_fee': '20.00',
    'min_order_amount': '300.00',
    'estimated_prep_time': 30,
    'is_active': true,
    'is_approved': true,
    'opening_time': '12:00:00',
    'closing_time': '22:00:00',
    'rating': '4.8',
    'reviews_count': 312,
  },
  {
    'id': 4,
    'name': 'Shawarma Station',
    'description': 'Lebanese-style wraps, platters and sides',
    'logo_url': null,
    'cover_url': null,
    'phone': '03007778888',
    'address_line': 'DHA Phase 6, Lane 5',
    'city': 'Karachi',
    'latitude': '24.8138',
    'longitude': '67.0670',
    'delivery_fee': '200.00',
    'platform_fee': '20.00',
    'min_order_amount': '400.00',
    'estimated_prep_time': 20,
    'is_active': true,
    'is_approved': true,
    'opening_time': '14:00:00',
    'closing_time': '02:00:00',
    'rating': '4.6',
    'reviews_count': 204,
  },
  {
    'id': 5,
    'name': 'Desi Dhaba',
    'description': 'Home-style Pakistani food — daal, karahi & more',
    'logo_url': null,
    'cover_url': null,
    'phone': '03009990000',
    'address_line': 'North Nazimabad, Block F',
    'city': 'Karachi',
    'latitude': '24.9445',
    'longitude': '67.0589',
    'delivery_fee': '100.00',
    'platform_fee': '20.00',
    'min_order_amount': '250.00',
    'estimated_prep_time': 40,
    'is_active': false, // Closed — to test closed state
    'is_approved': true,
    'opening_time': '07:00:00',
    'closing_time': '22:00:00',
    'rating': '4.3',
    'reviews_count': 189,
  },
];

final Map<int, List<Map<String, dynamic>>> _mockMenuByRestaurant = {
  // ── BURGER BARN ──────────────────────────────────────────
  1: [
    {
      'id': 1,
      'name': 'Burgers',
      'restaurant_id': 1,
      'sort_order': 0,
      'is_active': true,
      'items': [
        {
          'id': 101,
          'restaurant_id': 1,
          'category_id': 1,
          'name': 'Classic Smash Burger',
          'description':
              'Double smash patty, American cheese, pickles, special sauce',
          'image_url': null,
          'price': '650.00',
          'is_available': true,
          'is_featured': true,
          'sort_order': 0,
        },
        {
          'id': 102,
          'restaurant_id': 1,
          'category_id': 1,
          'name': 'BBQ Bacon Burger',
          'description':
              'Smoky BBQ sauce, crispy beef strips, cheddar, onion rings',
          'image_url': null,
          'price': '850.00',
          'is_available': true,
          'is_featured': false,
          'sort_order': 1,
        },
        {
          'id': 103,
          'restaurant_id': 1,
          'category_id': 1,
          'name': 'Mushroom Swiss Burger',
          'description': 'Sautéed mushrooms, Swiss cheese, garlic aioli',
          'image_url': null,
          'price': '750.00',
          'is_available': true,
          'is_featured': false,
          'sort_order': 2,
        },
        {
          'id': 104,
          'restaurant_id': 1,
          'category_id': 1,
          'name': 'Veggie Burger',
          'description': 'Plant-based patty, lettuce, tomato, chipotle mayo',
          'image_url': null,
          'price': '550.00',
          'is_available': false,
          'is_featured': false,
          'sort_order': 3,
        },
      ],
    },
    {
      'id': 2,
      'name': 'Sides',
      'restaurant_id': 1,
      'sort_order': 1,
      'is_active': true,
      'items': [
        {
          'id': 105,
          'restaurant_id': 1,
          'category_id': 2,
          'name': 'Loaded Fries',
          'description': 'Crispy fries with cheese sauce and jalapeños',
          'image_url': null,
          'price': '350.00',
          'is_available': true,
          'is_featured': false,
          'sort_order': 0,
        },
        {
          'id': 106,
          'restaurant_id': 1,
          'category_id': 2,
          'name': 'Onion Rings',
          'description': 'Golden battered onion rings with dipping sauce',
          'image_url': null,
          'price': '280.00',
          'is_available': true,
          'is_featured': false,
          'sort_order': 1,
        },
        {
          'id': 107,
          'restaurant_id': 1,
          'category_id': 2,
          'name': 'Coleslaw',
          'description': 'Creamy homemade coleslaw',
          'image_url': null,
          'price': '150.00',
          'is_available': true,
          'is_featured': false,
          'sort_order': 2,
        },
      ],
    },
    {
      'id': 3,
      'name': 'Drinks',
      'restaurant_id': 1,
      'sort_order': 2,
      'is_active': true,
      'items': [
        {
          'id': 108,
          'restaurant_id': 1,
          'category_id': 3,
          'name': 'Chocolate Milkshake',
          'description': 'Thick and creamy chocolate milkshake',
          'image_url': null,
          'price': '350.00',
          'is_available': true,
          'is_featured': false,
          'sort_order': 0,
        },
        {
          'id': 109,
          'restaurant_id': 1,
          'category_id': 3,
          'name': 'Strawberry Milkshake',
          'description': 'Fresh strawberry milkshake',
          'image_url': null,
          'price': '350.00',
          'is_available': true,
          'is_featured': false,
          'sort_order': 1,
        },
        {
          'id': 110,
          'restaurant_id': 1,
          'category_id': 3,
          'name': 'Soft Drink',
          'description': 'Pepsi, 7Up or Mirinda — 500ml',
          'image_url': null,
          'price': '120.00',
          'is_available': true,
          'is_featured': false,
          'sort_order': 2,
        },
      ],
    },
  ],

  // ── PIZZA PALACE ─────────────────────────────────────────
  2: [
    {
      'id': 4,
      'name': 'Pizzas',
      'restaurant_id': 2,
      'sort_order': 0,
      'is_active': true,
      'items': [
        {
          'id': 201,
          'restaurant_id': 2,
          'category_id': 4,
          'name': 'Margherita',
          'description': 'Classic tomato sauce, fresh mozzarella, basil',
          'image_url': null,
          'price': '950.00',
          'is_available': true,
          'is_featured': true,
          'sort_order': 0,
        },
        {
          'id': 202,
          'restaurant_id': 2,
          'category_id': 4,
          'name': 'BBQ Chicken',
          'description': 'Grilled chicken, BBQ sauce, red onions, mozzarella',
          'image_url': null,
          'price': '1150.00',
          'is_available': true,
          'is_featured': false,
          'sort_order': 1,
        },
        {
          'id': 203,
          'restaurant_id': 2,
          'category_id': 4,
          'name': 'Pepperoni Supreme',
          'description': 'Double pepperoni, mozzarella, tomato sauce',
          'image_url': null,
          'price': '1250.00',
          'is_available': true,
          'is_featured': false,
          'sort_order': 2,
        },
        {
          'id': 204,
          'restaurant_id': 2,
          'category_id': 4,
          'name': 'Veggie Delight',
          'description': 'Bell peppers, mushrooms, olives, onions, tomatoes',
          'image_url': null,
          'price': '900.00',
          'is_available': true,
          'is_featured': false,
          'sort_order': 3,
        },
      ],
    },
    {
      'id': 5,
      'name': 'Sides & Drinks',
      'restaurant_id': 2,
      'sort_order': 1,
      'is_active': true,
      'items': [
        {
          'id': 205,
          'restaurant_id': 2,
          'category_id': 5,
          'name': 'Garlic Bread',
          'description': 'Toasted bread with garlic butter',
          'image_url': null,
          'price': '280.00',
          'is_available': true,
          'is_featured': false,
          'sort_order': 0,
        },
        {
          'id': 206,
          'restaurant_id': 2,
          'category_id': 5,
          'name': 'Caesar Salad',
          'description': 'Romaine, parmesan, croutons, Caesar dressing',
          'image_url': null,
          'price': '450.00',
          'is_available': true,
          'is_featured': false,
          'sort_order': 1,
        },
        {
          'id': 207,
          'restaurant_id': 2,
          'category_id': 5,
          'name': 'Soft Drink',
          'description': 'Pepsi, 7Up or Mirinda — 500ml',
          'image_url': null,
          'price': '120.00',
          'is_available': true,
          'is_featured': false,
          'sort_order': 2,
        },
      ],
    },
  ],

  // ── BIRYANI HOUSE ────────────────────────────────────────
  3: [
    {
      'id': 6,
      'name': 'Biryani',
      'restaurant_id': 3,
      'sort_order': 0,
      'is_active': true,
      'items': [
        {
          'id': 301,
          'restaurant_id': 3,
          'category_id': 6,
          'name': 'Chicken Biryani (Full)',
          'description':
              'Aromatic dum biryani with tender chicken, raita and salad',
          'image_url': null,
          'price': '650.00',
          'is_available': true,
          'is_featured': true,
          'sort_order': 0,
        },
        {
          'id': 302,
          'restaurant_id': 3,
          'category_id': 6,
          'name': 'Chicken Biryani (Half)',
          'description': 'Half portion of our famous chicken biryani',
          'image_url': null,
          'price': '380.00',
          'is_available': true,
          'is_featured': false,
          'sort_order': 1,
        },
        {
          'id': 303,
          'restaurant_id': 3,
          'category_id': 6,
          'name': 'Mutton Biryani (Full)',
          'description': 'Slow-cooked mutton dum biryani with raita',
          'image_url': null,
          'price': '950.00',
          'is_available': true,
          'is_featured': false,
          'sort_order': 2,
        },
        {
          'id': 304,
          'restaurant_id': 3,
          'category_id': 6,
          'name': 'Beef Biryani (Full)',
          'description': 'Spiced beef biryani with fried onions',
          'image_url': null,
          'price': '750.00',
          'is_available': true,
          'is_featured': false,
          'sort_order': 3,
        },
      ],
    },
    {
      'id': 7,
      'name': 'Extras',
      'restaurant_id': 3,
      'sort_order': 1,
      'is_active': true,
      'items': [
        {
          'id': 305,
          'restaurant_id': 3,
          'category_id': 7,
          'name': 'Raita',
          'description': 'Yogurt with cucumber and mint',
          'image_url': null,
          'price': '80.00',
          'is_available': true,
          'is_featured': false,
          'sort_order': 0,
        },
        {
          'id': 306,
          'restaurant_id': 3,
          'category_id': 7,
          'name': 'Cold Drink',
          'description': 'Pepsi or 7Up — 1.5L bottle',
          'image_url': null,
          'price': '180.00',
          'is_available': true,
          'is_featured': false,
          'sort_order': 1,
        },
      ],
    },
  ],

  // ── SHAWARMA STATION ─────────────────────────────────────
  4: [
    {
      'id': 8,
      'name': 'Wraps',
      'restaurant_id': 4,
      'sort_order': 0,
      'is_active': true,
      'items': [
        {
          'id': 401,
          'restaurant_id': 4,
          'category_id': 8,
          'name': 'Chicken Shawarma Wrap',
          'description':
              'Marinated chicken, garlic sauce, pickles, fries in pita',
          'image_url': null,
          'price': '350.00',
          'is_available': true,
          'is_featured': true,
          'sort_order': 0,
        },
        {
          'id': 402,
          'restaurant_id': 4,
          'category_id': 8,
          'name': 'Beef Shawarma Wrap',
          'description': 'Spiced beef strips, tahini, tomatoes in pita',
          'image_url': null,
          'price': '420.00',
          'is_available': true,
          'is_featured': false,
          'sort_order': 1,
        },
        {
          'id': 403,
          'restaurant_id': 4,
          'category_id': 8,
          'name': 'Mixed Shawarma Wrap',
          'description': 'Chicken + beef, garlic sauce, pickles',
          'image_url': null,
          'price': '480.00',
          'is_available': true,
          'is_featured': false,
          'sort_order': 2,
        },
      ],
    },
    {
      'id': 9,
      'name': 'Platters',
      'restaurant_id': 4,
      'sort_order': 1,
      'is_active': true,
      'items': [
        {
          'id': 404,
          'restaurant_id': 4,
          'category_id': 9,
          'name': 'Chicken Platter (2 pax)',
          'description': 'Grilled chicken, rice, salad, hummus and pita',
          'image_url': null,
          'price': '1200.00',
          'is_available': true,
          'is_featured': false,
          'sort_order': 0,
        },
        {
          'id': 405,
          'restaurant_id': 4,
          'category_id': 9,
          'name': 'Mixed Platter (4 pax)',
          'description': 'Chicken + beef, rice, salad, hummus, pita and drinks',
          'image_url': null,
          'price': '2400.00',
          'is_available': true,
          'is_featured': false,
          'sort_order': 1,
        },
      ],
    },
    {
      'id': 10,
      'name': 'Sides',
      'restaurant_id': 4,
      'sort_order': 2,
      'is_active': true,
      'items': [
        {
          'id': 406,
          'restaurant_id': 4,
          'category_id': 10,
          'name': 'French Fries',
          'description': 'Crispy golden fries with ketchup',
          'image_url': null,
          'price': '220.00',
          'is_available': true,
          'is_featured': false,
          'sort_order': 0,
        },
        {
          'id': 407,
          'restaurant_id': 4,
          'category_id': 10,
          'name': 'Hummus with Pita',
          'description': 'Creamy hummus with warm pita bread',
          'image_url': null,
          'price': '280.00',
          'is_available': true,
          'is_featured': false,
          'sort_order': 1,
        },
        {
          'id': 408,
          'restaurant_id': 4,
          'category_id': 10,
          'name': 'Soft Drink',
          'description': 'Pepsi, 7Up or Mirinda',
          'image_url': null,
          'price': '100.00',
          'is_available': true,
          'is_featured': false,
          'sort_order': 2,
        },
      ],
    },
  ],
};

final _mockOrders = [
  {
    'id': 101,
    'order_number': 'ORD-20240112-ABCD',
    'customer_id': 1,
    'restaurant_id': 1,
    'rider_id': null,
    'delivery_address': 'House 12, Street 4, Gulshan-e-Iqbal',
    'delivery_city': 'Karachi',
    'delivery_latitude': '24.9217',
    'delivery_longitude': '67.0878',
    'subtotal': '1000.00',
    'delivery_fee': '180.00',
    'platform_fee': '20.00',
    'rider_payout': '160.00',
    'total_amount': '1180.00',
    'status': 'pending',
    'payment_method': 'cod',
    'payment_status': 'pending',
    'accepted_at': null,
    'ready_at': null,
    'dispatched_at': null,
    'delivered_at': null,
    'cancelled_at': null,
    'cancellation_reason': null,
    'special_instructions': null,
    'estimated_delivery_time': 45,
    'created_at': DateTime.now().toIso8601String(),
    'restaurant': {
      'id': 1,
      'name': 'Burger Barn',
      'logo_url': null,
      'cover_url': null,
      'address_line': 'Shop 5, Block 10, Gulshan-e-Iqbal',
      'city': 'Karachi',
      'latitude': '24.9217',
      'longitude': '67.0878',
      'delivery_fee': '180.00',
      'platform_fee': '20.00',
      'min_order_amount': '0.00',
      'estimated_prep_time': 25,
      'is_active': true,
      'is_approved': true,
      'rating': '4.5',
      'reviews_count': 128,
    },
    'items': [
      {
        'id': 1,
        'order_id': 101,
        'menu_item_id': 101,
        'name': 'Classic Smash Burger',
        'price': '650.00',
        'quantity': 1,
        'line_total': '650.00',
        'special_note': null,
      },
      {
        'id': 2,
        'order_id': 101,
        'menu_item_id': 105,
        'name': 'Loaded Fries',
        'price': '350.00',
        'quantity': 1,
        'line_total': '350.00',
        'special_note': null,
      },
    ],
  },
  {
    'id': 102,
    'order_number': 'ORD-20240111-BCDE',
    'customer_id': 1,
    'restaurant_id': 3,
    'rider_id': null,
    'delivery_address': 'House 12, Street 4, Gulshan-e-Iqbal',
    'delivery_city': 'Karachi',
    'delivery_latitude': '24.9217',
    'delivery_longitude': '67.0878',
    'subtotal': '650.00',
    'delivery_fee': '120.00',
    'platform_fee': '20.00',
    'rider_payout': '100.00',
    'total_amount': '770.00',
    'status': 'delivered',
    'payment_method': 'cod',
    'payment_status': 'collected',
    'accepted_at':
        DateTime.now().subtract(const Duration(hours: 2)).toIso8601String(),
    'ready_at': DateTime.now()
        .subtract(const Duration(hours: 1, minutes: 30))
        .toIso8601String(),
    'dispatched_at':
        DateTime.now().subtract(const Duration(hours: 1)).toIso8601String(),
    'delivered_at':
        DateTime.now().subtract(const Duration(minutes: 30)).toIso8601String(),
    'cancelled_at': null,
    'cancellation_reason': null,
    'special_instructions': 'Extra raita please',
    'estimated_delivery_time': 50,
    'created_at': DateTime.now()
        .subtract(const Duration(hours: 2, minutes: 30))
        .toIso8601String(),
    'restaurant': {
      'id': 3,
      'name': 'Biryani House',
      'logo_url': null,
      'cover_url': null,
      'address_line': 'Burns Road, Saddar',
      'city': 'Karachi',
      'latitude': '24.8554',
      'longitude': '67.0148',
      'delivery_fee': '120.00',
      'platform_fee': '20.00',
      'min_order_amount': '300.00',
      'estimated_prep_time': 30,
      'is_active': true,
      'is_approved': true,
      'rating': '4.8',
      'reviews_count': 312,
    },
    'items': [
      {
        'id': 3,
        'order_id': 102,
        'menu_item_id': 301,
        'name': 'Chicken Biryani (Full)',
        'price': '650.00',
        'quantity': 1,
        'line_total': '650.00',
        'special_note': null,
      },
    ],
  },
  {
    'id': 103,
    'order_number': 'ORD-20240110-CDEF',
    'customer_id': 1,
    'restaurant_id': 2,
    'rider_id': null,
    'delivery_address': 'House 12, Street 4, Gulshan-e-Iqbal',
    'delivery_city': 'Karachi',
    'delivery_latitude': '24.9217',
    'delivery_longitude': '67.0878',
    'subtotal': '950.00',
    'delivery_fee': '150.00',
    'platform_fee': '20.00',
    'rider_payout': '130.00',
    'total_amount': '1100.00',
    'status': 'cancelled',
    'payment_method': 'cod',
    'payment_status': 'pending',
    'accepted_at': null,
    'ready_at': null,
    'dispatched_at': null,
    'delivered_at': null,
    'cancelled_at':
        DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
    'cancellation_reason': 'Restaurant not available',
    'special_instructions': null,
    'estimated_delivery_time': 55,
    'created_at':
        DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
    'restaurant': {
      'id': 2,
      'name': 'Pizza Palace',
      'logo_url': null,
      'cover_url': null,
      'address_line': '23 Tariq Road, PECHS',
      'city': 'Karachi',
      'latitude': '24.8697',
      'longitude': '67.0601',
      'delivery_fee': '150.00',
      'platform_fee': '20.00',
      'min_order_amount': '500.00',
      'estimated_prep_time': 35,
      'is_active': true,
      'is_approved': true,
      'rating': '4.2',
      'reviews_count': 87,
    },
    'items': [
      {
        'id': 4,
        'order_id': 103,
        'menu_item_id': 201,
        'name': 'Margherita',
        'price': '950.00',
        'quantity': 1,
        'line_total': '950.00',
        'special_note': null,
      },
    ],
  },
];

final List<Map<String, dynamic>> _mockAddresses = [
  {
    'id': 1,
    'user_id': 1,
    'label': 'Home',
    'address_line': 'House 12, Street 4, Block B, Gulshan-e-Iqbal',
    'city': 'Karachi',
    'latitude': '24.9217',
    'longitude': '67.0878',
    'is_default': true,
  },
  {
    'id': 2,
    'user_id': 1,
    'label': 'Work',
    'address_line': 'Office 5B, 3rd Floor, Tech Tower, Clifton',
    'city': 'Karachi',
    'latitude': '24.8138',
    'longitude': '67.0301',
    'is_default': false,
  },
];

final _mockNotifications = [
  {
    'id': 1,
    'user_id': 1,
    'title': 'Order Placed! 🛒',
    'body': 'Your order ORD-20240112-ABCD has been sent to Burger Barn.',
    'type': 'order_placed',
    'is_read': false,
    'created_at':
        DateTime.now().subtract(const Duration(minutes: 5)).toIso8601String(),
    'data': {'order_id': 101},
  },
  {
    'id': 2,
    'user_id': 1,
    'title': 'Order Delivered 🎉',
    'body': 'Your Biryani House order has been delivered. Enjoy your meal!',
    'type': 'order_delivered',
    'is_read': false,
    'created_at':
        DateTime.now().subtract(const Duration(minutes: 30)).toIso8601String(),
    'data': {'order_id': 102},
  },
  {
    'id': 3,
    'user_id': 1,
    'title': 'Order Cancelled ❌',
    'body':
        'Your Pizza Palace order was cancelled. We apologize for the inconvenience.',
    'type': 'order_cancelled',
    'is_read': true,
    'created_at':
        DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
    'data': {'order_id': 103},
  },
];
