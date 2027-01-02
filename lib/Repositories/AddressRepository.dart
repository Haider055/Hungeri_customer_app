import '../models/SavedAddress.dart';
import '../services/ApiService.dart';

/// The signed-in customer's saved addresses.
class AddressRepository {
  final _api = ApiService.instance;

  static SavedAddress _one(dynamic res) =>
      SavedAddress.fromJson((res['data'] as Map).cast<String, dynamic>());

  /// GET /addresses — the default first.
  Future<List<SavedAddress>> list() async {
    final res = await _api.get('/addresses');
    return (res['data'] as List)
        .whereType<Map>()
        .map((e) => SavedAddress.fromJson(e.cast<String, dynamic>()))
        .toList();
  }

  Future<SavedAddress> create(SavedAddress a) async =>
      _one(await _api.post('/addresses', a.toBody()));

  Future<SavedAddress> update(SavedAddress a) async =>
      _one(await _api.put('/addresses/${a.id}', a.toBody()));

  Future<void> setDefault(String id) =>
      _api.post('/addresses/$id/default', const {});

  Future<void> delete(String id) => _api.delete('/addresses/$id');
}
