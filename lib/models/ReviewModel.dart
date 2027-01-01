/// A customer's review of an order, as shown on the order and on the
/// restaurant's page.
class ReviewModel {
  final String id;
  final String author;
  final int rating;
  final int? foodRating;

  /// Thumb for the rider: null when not answered.
  final bool? riderLiked;
  final String comment;
  final List<ReviewPhoto> photos;
  final List<ReviewDish> dishes;

  /// The restaurant's answer. Once there is one, the review is final.
  final String? reply;
  final DateTime createdAt;

  const ReviewModel({
    required this.id,
    required this.author,
    required this.rating,
    this.foodRating,
    this.riderLiked,
    this.comment = '',
    this.photos = const [],
    this.dishes = const [],
    this.reply,
    required this.createdAt,
  });

  factory ReviewModel.fromJson(Map<String, dynamic> j) {
    List<Map<String, dynamic>> maps(String k) => ((j[k] as List?) ?? const [])
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList();
    final reply = j['reply'];
    return ReviewModel(
      id: j['id']?.toString() ?? '',
      author: j['author']?.toString() ?? '',
      rating: int.tryParse('${j['rating']}') ?? 0,
      foodRating: int.tryParse('${j['food_rating']}'),
      riderLiked: j['rider_liked'] is bool ? j['rider_liked'] as bool : null,
      comment: j['comment']?.toString() ?? '',
      photos: maps('photos')
          .map((p) => ReviewPhoto('${p['id']}', '${p['url']}'))
          .toList(),
      dishes: maps('items')
          .map((d) => ReviewDish(
              '${d['item']}', d['name']?.toString() ?? '', d['liked'] == true))
          .toList(),
      reply: reply is Map ? reply['body']?.toString() : null,
      createdAt:
          DateTime.tryParse('${j['created_at']}')?.toLocal() ?? DateTime.now(),
    );
  }
}

class ReviewPhoto {
  final String id;
  final String url;
  const ReviewPhoto(this.id, this.url);
}

class ReviewDish {
  /// The order line's id.
  final String itemId;
  final String name;
  final bool liked;
  const ReviewDish(this.itemId, this.name, this.liked);
}

/// All of a restaurant's ratings in numbers.
class ReviewSummary {
  final double? average;
  final int count;

  /// How many reviews gave 5, 4, … 1 stars.
  final Map<int, int> stars;
  const ReviewSummary({this.average, this.count = 0, this.stars = const {}});

  factory ReviewSummary.fromJson(Map<String, dynamic> j) => ReviewSummary(
        average: double.tryParse('${j['average']}'),
        count: int.tryParse('${j['count']}') ?? 0,
        stars: {
          for (final e in ((j['stars'] as Map?) ?? const {}).entries)
            int.parse('${e.key}'): int.tryParse('${e.value}') ?? 0,
        },
      );
}

/// A problem the customer reported on an order.
class OrderIssue {
  final String typeLabel;
  final String message;
  final bool isResolved;

  /// What Hungeri answered.
  final String? resolution;

  const OrderIssue({
    required this.typeLabel,
    required this.message,
    required this.isResolved,
    this.resolution,
  });

  factory OrderIssue.fromJson(Map<String, dynamic> j) => OrderIssue(
        typeLabel: j['type_label']?.toString() ?? 'Problem',
        message: j['message']?.toString() ?? '',
        isResolved: j['status'] == 'resolved',
        resolution: j['resolution']?.toString(),
      );

  /// What can be reported, with the words the customer sees.
  static const types = {
    'missing_item': 'Something was missing',
    'wrong_item': 'Wrong item',
    'damaged': 'Spilled or damaged',
    'quality': 'Food quality',
    'late': 'Arrived late',
    'other': 'Something else',
  };
}
