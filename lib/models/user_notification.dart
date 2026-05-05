class UserNotification {
  final String id;
  final String type;
  final String title;
  final String message;
  final String? relatedOrderId;
  final bool isRead;
  final DateTime createdAt;

  UserNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.relatedOrderId,
    required this.isRead,
    required this.createdAt,
  });
}
