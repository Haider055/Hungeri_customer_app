import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../Repositories/NotificationRepository.dart';
import 'session_service.dart';

/// How many notifications the customer hasn't read, for the badges.
class InboxService extends GetxService with WidgetsBindingObserver {
  static InboxService get to => Get.find<InboxService>();

  final _repo = NotificationRepository();
  final RxInt unread = 0.obs;
  Worker? _session;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _session = ever(SessionService.to.isLoggedIn, (_) => refresh());
    refresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }

  Future<void> refresh() async {
    if (!SessionService.to.isLoggedIn.value) {
      unread.value = 0;
      return;
    }
    try {
      unread.value = await _repo.unreadCount();
    } catch (e) {
      debugPrint('[Inbox] unread count failed: $e');
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _session?.dispose();
    super.onClose();
  }
}
