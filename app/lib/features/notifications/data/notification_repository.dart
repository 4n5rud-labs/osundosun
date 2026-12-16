import 'notification_models.dart';

/// 알림함과 알림 설정의 경계. 서버는 /me/notifications, /me/notification-settings.
abstract interface class NotificationRepository {
  /// 최신순 한 쪽. GET /me/notifications?cursor=. [cursor]가 null이면 첫 쪽.
  Future<NotificationPage> inbox({String? cursor});

  /// GET /me/notifications/unread.
  Future<bool> hasUnread();

  /// 알림함을 열면 부른다. POST /me/notifications/read-all.
  Future<void> markAllRead();

  /// GET /me/notification-settings.
  Future<NotificationSettings> settings();

  /// PUT /me/notification-settings(통째로).
  Future<NotificationSettings> saveSettings(NotificationSettings settings);
}
