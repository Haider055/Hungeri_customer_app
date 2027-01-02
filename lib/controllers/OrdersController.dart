import 'package:get/get.dart';
import '../models/OrderModel.dart';
import '../Repositories/OrderRepository.dart';
import '../services/ApiService.dart';
import '../services/active_orders_service.dart';
import '../services/session_service.dart';

class OrdersController extends GetxController {
  final RxList<OrderModel> orders = <OrderModel>[].obs;
  final _repo = OrderRepository();
  final RxBool isLoading = true.obs;
  final RxString error = ''.obs;

  final RxBool hasMore = false.obs;
  final RxBool isLoadingMore = false.obs;
  int _page = 1;

  final SessionService session = SessionService.to;

  @override
  void onInit() {
    super.onInit();
    fetchOrders();
    // Load as soon as a guest signs in; empty the list on sign-out.
    ever(session.isLoggedIn, (_) => fetchOrders());
  }

  Future<void> fetchOrders() async {
    if (!session.isLoggedIn.value) {
      orders.clear();
      hasMore.value = false;
      error.value = '';
      isLoading.value = false;
      return;
    }
    try {
      isLoading.value = true;
      error.value = '';
      final page = await _repo.getOrdersPage(1);
      final data = page.items;
      _page = 1;
      hasMore.value = page.hasMore;
      ActiveOrdersService.to.syncFrom(data);
      orders.value = data.map((o) => OrderModel.fromJson(o)).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } catch (e) {
      error.value = e is ApiException ? e.message : 'Could not load your orders.';
    } finally {
      isLoading.value = false;
    }
  }

  /// The next 20 older orders.
  Future<void> loadMore() async {
    if (!hasMore.value || isLoading.value || isLoadingMore.value) return;
    isLoadingMore.value = true;
    try {
      final page = await _repo.getOrdersPage(_page + 1);
      _page++;
      hasMore.value = page.hasMore;
      // A new order since page 1 shifts the pages, so the same one can
      // come back.
      final seen = orders.map((o) => o.id).toSet();
      orders.addAll(page.items
          .map(OrderModel.fromJson)
          .where((o) => seen.add(o.id)));
    } on ApiException catch (e) {
      Get.snackbar('Could not load older orders', e.message,
          snackPosition: SnackPosition.BOTTOM);
    } finally {
      isLoadingMore.value = false;
    }
  }

  List<OrderModel> get active => orders.where((o) => o.isActive).toList();
  List<OrderModel> get past => orders.where((o) => !o.isActive).toList();

  @override
  Future<void> refresh() => fetchOrders();
}
