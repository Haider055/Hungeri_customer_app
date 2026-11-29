import 'package:get/get.dart';
import '../services/mock_service.dart';

class NotificationsController extends GetxController {
  final RxList<Map<String, dynamic>> notifications = <Map<String, dynamic>>[].obs;
  final RxBool isLoading = true.obs;

  @override
  void onInit() {
    super.onInit();
    fetch();
  }

  Future<void> fetch() async {
    isLoading.value = true;
    notifications.value = await MockService.instance.getNotifications();
    isLoading.value = false;
  }

  void markRead(int index) {
    notifications[index] = {...notifications[index], 'is_read': true};
  }

  int get unreadCount =>
      notifications.where((n) => n['is_read'] != true).length;
}
