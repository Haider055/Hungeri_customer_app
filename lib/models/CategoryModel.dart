class CategoryModel {
  final String id;
  final String name;
  final String imageUrl;
  final int restaurantCount;

  const CategoryModel({
    required this.id,
    required this.name,
    this.imageUrl = '',
    this.restaurantCount = 0,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> j) {
    return CategoryModel(
      id: j['id']?.toString() ?? '',
      name: j['name']?.toString() ?? '',
      imageUrl: j['image_url']?.toString() ?? '',
      restaurantCount: j['restaurant_count'] is int ? j['restaurant_count'] : 0,
    );
  }
}
