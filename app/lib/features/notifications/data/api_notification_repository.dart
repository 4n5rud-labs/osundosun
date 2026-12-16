import '../../../core/api/api_client.dart';
import '../../../core/api/json_read.dart';
import '../../../core/util/date_format.dart';
import 'notification_models.dart';
import 'notification_repository.dart';

/// [NotificationRepository]의 서버 구현. 서버 NotificationController(/me/...)와 같다.
///
/// 알림은 사람에 붙지만 알림함은 지금 보는 가족 것만 보여 준다(familyId 조건).
/// 다른 가족 알림까지 섞으면 왼쪽 캐릭터(actorId)를 지금 가족 구성원에서 찾지 못해서다.
class ApiNotificationRepository implements NotificationRepository {
  ApiNotificationRepository(this._api, this._familyId);

  final ApiClient _api;
  final String _familyId;

  /// 한 쪽에 50개. 22명 대가족이면 일주일 안에 50개를 넘으므로, 화면 끝의 "이전 알림 더 보기"가 [cursor]로 다음 쪽을 받는다.
  @override
  Future<NotificationPage> inbox({String? cursor}) async {
    final body = await _api.getJson(
      '/api/v1/me/notifications',
      query: {
        if (_familyId.isNotEmpty) 'familyId': _familyId,
        'size': 50,
        'cursor': ?cursor,
      },
    );
    final now = DateTime.now();
    final items = JsonRead.list(body['notifications']).map((item) {
      return AppNotification(
        id: item['id'] as String,
        kind: JsonRead.enumOf(NotificationKind.values, item['kind']),
        title: item['title'] as String,
        detail: item['detail'] as String? ?? '',
        unread: item['unread'] as bool,
        dayGroup: KDate.relativeDay(JsonRead.instant(item['createdAt']), now),
        actorId: item['actorId'] as String?,
        targetId: item['targetId'] as String?,
      );
    }).toList();
    return NotificationPage(
      items: items,
      nextCursor: body['nextCursor'] as String?,
    );
  }

  @override
  Future<bool> hasUnread() async {
    final body = await _api.getJson('/api/v1/me/notifications/unread');
    return body['hasUnread'] as bool;
  }

  @override
  Future<void> markAllRead() => _api.post('/api/v1/me/notifications/read-all');

  @override
  Future<NotificationSettings> settings() async =>
      _settings(await _api.getJson('/api/v1/me/notification-settings'));

  @override
  Future<NotificationSettings> saveSettings(
    NotificationSettings settings,
  ) async => _settings(
    await _api.put(
      '/api/v1/me/notification-settings',
      body: {
        'dailyPick': settings.dailyPick,
        'familyStatus': settings.familyStatus,
        'reactions': settings.reactions,
        'events': settings.events,
        'album': settings.album,
        'quietHours': settings.quietHours,
        'quietStartHour': settings.quietStartHour,
        'quietEndHour': settings.quietEndHour,
      },
    ) as Json,
  );

  static NotificationSettings _settings(Json body) => NotificationSettings(
    dailyPick: body['dailyPick'] as bool,
    familyStatus: body['familyStatus'] as bool,
    reactions: body['reactions'] as bool,
    events: body['events'] as bool,
    album: body['album'] as bool,
    quietHours: body['quietHours'] as bool,
    quietStartHour: body['quietStartHour'] as int,
    quietEndHour: body['quietEndHour'] as int,
  );
}
