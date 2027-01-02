import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../Repositories/RestaurantRepository.dart';
import '../models/CartModel.dart';
import '../models/MenuModel.dart';
import '../models/RestaurantModel.dart';
import '../services/ApiService.dart';
import '../services/address_book.dart';
import 'CartController.dart';

class RestaurantDetailController extends GetxController {
  final String restaurantId;
  final RestaurantModel? initialRestaurant;
  RestaurantDetailController(this.restaurantId, {this.initialRestaurant});

  final _repo = RestaurantRepository();
  final CartController cart = Get.find<CartController>();

  final Rxn<RestaurantModel> restaurant = Rxn<RestaurantModel>();
  final RxList<MenuCategoryModel> categories = <MenuCategoryModel>[].obs;
  final RxBool isLoading = true.obs;
  final RxString error = ''.obs;
  final RxInt selectedCategoryIndex = 0.obs;

  final ScrollController scrollController = ScrollController();
  List<GlobalKey> categoryKeys = [];
  List<GlobalKey> tabKeys = [];
  final ScrollController tabScrollController = ScrollController();
  final GlobalKey tabBarKey = GlobalKey();

  /// Height of everything pinned above the menu (status bar + app bar + tab
  /// bar). Set by the screen so scroll-spy and tap-to-scroll line up with it.
  double pinnedTop = 0;

  @override
  void onInit() {
    super.onInit();
    ever(selectedCategoryIndex, (_) => _revealSelectedTab());
    _load();
  }

  Future<void> _load() async {
    try {
      isLoading.value = true;
      error.value = '';

      restaurant.value = initialRestaurant;
      final place = AddressBook.to.current.value;
      final (fresh, menu) = await _repo.getWithMenu(restaurantId,
          lat: place?.latitude, lng: place?.longitude);
      restaurant.value = fresh;
      categories.value = menu.where((c) => c.isActive).toList();
      categoryKeys = List.generate(categories.length, (_) => GlobalKey());
      tabKeys = List.generate(categories.length, (_) => GlobalKey());
    } catch (e) {
      error.value = e is ApiException && e.statusCode == 404
          ? 'This restaurant isn\'t taking orders right now.'
          : 'Could not load the menu. Please try again.';
    } finally {
      isLoading.value = false;
    }
  }

  double? _sectionTop(int i) {
    final box = categoryKeys[i].currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached) return null;
    return box.localToGlobal(Offset.zero).dy;
  }

  // Keeps the highlighted tab visible in the horizontal tab bar.
  void _revealSelectedTab() {
    final i = selectedCategoryIndex.value;
    if (i >= tabKeys.length) return;
    if (!tabScrollController.hasClients) return;
    final tab = tabKeys[i].currentContext?.findRenderObject();
    final bar = tabBarKey.currentContext?.findRenderObject();
    if (tab is! RenderBox || bar is! RenderBox) return;
    if (!tab.attached || !bar.attached) return;
    // Scroll only the horizontal tab bar (Scrollable.ensureVisible would also
    // scroll the outer vertical list and jump it back to the top).
    final tabLeft = tab.localToGlobal(Offset.zero, ancestor: bar).dx;
    final pos = tabScrollController.position;
    final target = (pos.pixels + tabLeft + tab.size.width / 2 - bar.size.width / 2)
        .clamp(pos.minScrollExtent, pos.maxScrollExtent);
    tabScrollController.animateTo(target,
        duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  }

  Future<void> selectCategory(int index) async {
    selectedCategoryIndex.value = index;
    final top = _sectionTop(index);
    if (top == null || !scrollController.hasClients) return;
    final pos = scrollController.position;
    final target = (pos.pixels + top - pinnedTop)
        .clamp(pos.minScrollExtent, pos.maxScrollExtent);
    await scrollController.animateTo(target,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut);
  }

  Future<void> addToCart(
    MenuItemModel item, {
    int quantity = 1,
    String? note,
    MenuVariantModel? variant,
    List<SelectedOptionRound> selections = const [],
  }) async {
    final r = restaurant.value;
    if (r == null) return;
    await cart.addItem(item, r,
        quantity: quantity,
        note: note,
        variant: variant,
        selections: selections);
  }

  @override
  void onClose() {
    scrollController.dispose();
    tabScrollController.dispose();
    super.onClose();
  }
}
