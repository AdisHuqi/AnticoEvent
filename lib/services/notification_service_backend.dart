import '../models/user_notification.dart';
import 'api_client.dart';

class NotificationServiceBackend {
  static Future<List<UserNotification>> getMyNotifications() async {
    try {
      final response = await ApiClient.get('/notifications/mine');
      final rawNotifications = response['notifications'];
      if (rawNotifications is! List) {
        return const [];
      }

      return rawNotifications.whereType<Map>().map((rawNotification) {
        final notification = Map<String, dynamic>.from(rawNotification);
        return UserNotification(
          id: notification['id']?.toString() ?? '',
          type: notification['type']?.toString() ?? 'general',
          title: notification['title']?.toString() ?? 'Message',
          message: notification['message']?.toString() ?? '',
          relatedOrderId: notification['related_order_id']?.toString(),
          isRead: notification['is_read'] == true ||
              notification['is_read']?.toString() == '1',
          createdAt: notification['created_at'] != null
              ? DateTime.tryParse(notification['created_at'].toString()) ??
                  DateTime.now()
              : DateTime.now(),
        );
      }).toList();
    } catch (e) {
      throw Exception('Failed to fetch notifications: $e');
    }
  }

  static Future<int> getUnreadCount() async {
    try {
      final response = await ApiClient.get('/notifications/unread-count');
      final unreadCount = response['unreadCount'];
      if (unreadCount is num) {
        return unreadCount.toInt();
      }
      return int.tryParse(unreadCount?.toString() ?? '') ?? 0;
    } catch (e) {
      throw Exception('Failed to fetch unread notification count: $e');
    }
  }

  static Future<bool> markAllRead() async {
    try {
      final response = await ApiClient.post(
        '/notifications/read-all',
        body: {},
      );
      return response['message'] != null;
    } catch (e) {
      throw Exception('Failed to mark notifications read: $e');
    }
  }
}
