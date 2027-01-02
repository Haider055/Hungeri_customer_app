import '../models/RestaurantModel.dart';
import '../services/ApiService.dart';

/// The restaurants the signed-in customer hearted.
class FavouriteRepository {
  final _api = ApiService.instance;

  /// GET /favourites — newest heart first.
  Future<List<RestaurantModel>> list({double? lat, double? lng}) async {
    final res = await _api.get('/favourites'
        '${lat != null && lng != null ? '?latitude=$lat&longitude=$lng' : ''}');
    return (res['data'] as List)
        .whereType<Map>()
        .map((r) => RestaurantModel.fromJson(r.cast<String, dynamic>()))
        .toList();
  }

  Future<void> add(String id) => _api.post('/favourites', {'restaurant': id});
  Future<void> remove(String id) => _api.delete('/favourites/$id');
}
