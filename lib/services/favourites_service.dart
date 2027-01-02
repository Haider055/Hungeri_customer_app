import 'package:get/get.dart';

import '../Repositories/FavouriteRepository.dart';
import '../models/RestaurantModel.dart';
import 'ApiService.dart';
import 'session_service.dart';

/// Hearts on restaurants. Each restaurant arrives with `is_favourite`; what
/// was tapped since then is kept here, so every screen shows the same heart.
class FavouritesService extends GetxService {
  static FavouritesService get to => Get.find<FavouritesService>();

  final _repo = FavouriteRepository();
  final RxMap<String, bool> _tapped = <String, bool>{}.obs;
  Worker? _session;

  @override
  void onInit() {
    super.onInit();
    _session = ever(SessionService.to.isLoggedIn, (_) => _tapped.clear());
  }

  bool isFavourite(RestaurantModel r) {
    final tapped = _tapped[r.id]; // read first so Obx tracks it
    return tapped ?? (SessionService.to.isLoggedIn.value && r.isFavourite);
  }

  Future<void> toggle(RestaurantModel r) async {
    if (!await SessionService.to.ensureSignedIn()) return;
    final was = isFavourite(r);
    _tapped[r.id] = !was;
    try {
      was ? await _repo.remove(r.id) : await _repo.add(r.id);
    } on ApiException catch (e) {
      _tapped[r.id] = was;
      Get.snackbar('Could not save your favourite', e.message,
          snackPosition: SnackPosition.BOTTOM);
    }
  }

  @override
  void onClose() {
    _session?.dispose();
    super.onClose();
  }
}
