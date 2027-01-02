import 'package:get/get.dart';

import '../Repositories/NotificationRepository.dart';
import '../models/NotificationModel.dart';
import '../routes/app_routes.dart';
import '../services/ApiService.dart';
import '../services/inbox_service.dart';
import '../services/session_service.dart';

class NotificationsController extends GetxController {
  final _repo = NotificationRepository();
  final InboxService _inbox = InboxService.to;

  final RxList<NotificationModel> notifications = <NotificationModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxBool isLoadingMore = false.obs;
  final RxBool hasMore = false.obs;
  final RxString error = ''.obs;
  int _page = 1;

  RxBool get isLoggedIn => SessionService.to.isLoggedIn;
  RxInt get unread => _inbox.unread;

  @override
  void onInit() {
    super.onInit();
    fetch();
  }

  Future<void> signIn() async {
    if (await SessionService.to.ensureSignedIn()) await fetch();
  }

  Future<void> fetch() async {
    if (!isLoggedIn.value) return;
    isLoading.value = true;
    error.value = '';
    try {
      final p = await _repo.page(1);
      _page = 1;
      notifications.value = p.items;
      hasMore.value = p.hasMore;
      unread.value = p.unread;
    } on ApiException catch (e) {
      error.value = e.message;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadMore() async {
    if (isLoadingMore.value || !hasMore.value) return;
    isLoadingMore.value = true;
    try {
      final p = await _repo.page(_page + 1);
      _page++;
      // One that arrived meanwhile pushes the others down a page.
      final seen = notifications.map((n) => n.id).toSet();
      notifications.addAll(p.items.where((n) => !seen.contains(n.id)));
      hasMore.value = p.hasMore;
      unread.value = p.unread;
    } on ApiException catch (e) {
      Get.snackbar('Could not load more', e.message,
          snackPosition: SnackPosition.BOTTOM);
    } finally {
      isLoadingMore.value = false;
    }
  }

  /// Marks it read, and opens the order it is about.
  void open(NotificationModel n) {
    if (!n.isRead) {
      final i = notifications.indexWhere((x) => x.id == n.id);
      if (i >= 0) notifications[i] = n.asRead();
      if (unread.value > 0) unread.value--;
      _repo.markRead(n.id).catchError((_) => _inbox.refresh());
    }
    if (n.orderId != null) {
      Get.toNamed(AppRoutes.orderDetail, arguments: n.orderId);
    }
  }

  Future<void> markAllRead() async {
    try {
      await _repo.markAllRead();
      notifications.value = notifications.map((n) => n.asRead()).toList();
      unread.value = 0;
    } on ApiException catch (e) {
      Get.snackbar('Could not mark them as read', e.message,
          snackPosition: SnackPosition.BOTTOM);
    }
  }
}
