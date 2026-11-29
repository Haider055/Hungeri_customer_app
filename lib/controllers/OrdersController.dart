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
      error.value = '';
      isLoading.value = false;
      return;
    }
    try {
      isLoading.value = true;
      error.value = '';
      final data = await _repo.getOrders();
      ActiveOrdersService.to.syncFrom(data);
      orders.value = data.map((o) => OrderModel.fromJson(o)).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } catch (e) {
      error.value = e is ApiException ? e.message : 'Could not load your orders.';
    } finally {
      isLoading.value = false;
    }
  }

  List<OrderModel> get active => orders.where((o) => o.isActive).toList();
  List<OrderModel> get past => orders.where((o) => !o.isActive).toList();

  @override
  Future<void> refresh() => fetchOrders();
}
