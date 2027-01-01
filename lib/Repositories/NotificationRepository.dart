import '../models/NotificationModel.dart';
import '../services/ApiService.dart';

/// The signed-in customer's notification inbox.
class NotificationRepository {
  final _api = ApiService.instance;

  /// GET /notifications — newest first.
  Future<NotificationsPage> page(int page) async {
    final res = await _api.get('/notifications?page=$page');
    final meta = res['meta'] as Map? ?? const {};
    return NotificationsPage(
      (res['data'] as List)
          .whereType<Map>()
          .map((e) => NotificationModel.fromJson(e.cast<String, dynamic>()))
          .toList(),
      hasMore: page < (int.tryParse('${meta['last_page']}') ?? 1),
      unread: int.tryParse('${meta['unread']}') ?? 0,
    );
  }

  Future<int> unreadCount() async {
    final res = await _api.get('/notifications/unread-count');
    return int.tryParse('${res['data']['unread']}') ?? 0;
  }

  Future<void> markRead(String id) =>
      _api.post('/notifications/$id/read', const {});

  Future<void> markAllRead() => _api.post('/notifications/read-all', const {});
}

class NotificationsPage {
  final List<NotificationModel> items;
  final bool hasMore;
  final int unread;
  const NotificationsPage(this.items,
      {required this.hasMore, required this.unread});
}
