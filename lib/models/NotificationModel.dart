class NotificationModel {
  final String id;
  final String title;
  final String body;

  /// The order's status when this was sent, if it is about an order's status.
  final String status;
  final String? orderId;
  final bool isRead;
  final DateTime createdAt;

  const NotificationModel({
    required this.id,
    required this.title,
    required this.body,
    required this.status,
    this.orderId,
    required this.isRead,
    required this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> j) {
    final data = j['data'] is Map ? j['data'] as Map : const {};
    final order = data['order_id']?.toString() ?? '';
    return NotificationModel(
      id: j['id'].toString(),
      title: data['title']?.toString() ?? 'Hungeri',
      body: data['body']?.toString() ?? '',
      status: data['status']?.toString() ?? '',
      orderId: order.isEmpty ? null : order,
      isRead: j['read_at'] != null,
      createdAt: DateTime.tryParse(j['created_at']?.toString() ?? '')
              ?.toLocal() ??
          DateTime.now(),
    );
  }

  NotificationModel asRead() => NotificationModel(
      id: id,
      title: title,
      body: body,
      status: status,
      orderId: orderId,
      isRead: true,
      createdAt: createdAt);
}
