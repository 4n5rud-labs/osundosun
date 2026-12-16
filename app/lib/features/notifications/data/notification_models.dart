/// 서버 NotificationKind와 같다. 이름은 서버 값을 camelCase로 바꾼 것.
enum NotificationKind {
  newMember,
  pickOpen,
  pickResult,
  status,
  reaction,
  photo,
  poll,
  event,
  anniversary,
}

/// 알림함 한 줄. [dayGroup]은 "오늘", "어제"처럼 묶을 이름(API를 붙이면 createdAt으로 앱이 만든다).
class AppNotification {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.title,
    required this.detail,
    required this.unread,
    required this.dayGroup,
    this.actorId,
    this.targetId,
  });

  final String id;
  final NotificationKind kind;
  final String title;
  final String detail;
  final bool unread;

  /// "오늘", "어제"처럼 묶는 제목.
  final String dayGroup;

  /// 소식을 만든 구성원. 이 사람의 캐릭터를 왼쪽에 그린다.
  final String? actorId;

  /// 누르면 열 대상. 오늘의 한 명은 날짜(2026-11-04), 사진과 투표와 일정은 id.
  final String? targetId;
}

/// 알림 설정 화면 값. 서버 NotificationSettingsRequest와 같은 모양이고 기본값도 같다(모두 켜짐, 22시부터 7시 조용히).
class NotificationSettings {
  const NotificationSettings({
    this.dailyPick = true,
    this.familyStatus = true,
    this.reactions = true,
    this.events = true,
    this.album = true,
    this.quietHours = true,
    this.quietStartHour = 22,
    this.quietEndHour = 7,
  });

  final bool dailyPick;
  final bool familyStatus;
  final bool reactions;
  final bool events;
  final bool album;
  final bool quietHours;
  final int quietStartHour;
  final int quietEndHour;

  NotificationSettings copyWith({
    bool? dailyPick,
    bool? familyStatus,
    bool? reactions,
    bool? events,
    bool? album,
    bool? quietHours,
    int? quietStartHour,
    int? quietEndHour,
  }) {
    return NotificationSettings(
      dailyPick: dailyPick ?? this.dailyPick,
      familyStatus: familyStatus ?? this.familyStatus,
      reactions: reactions ?? this.reactions,
      events: events ?? this.events,
      album: album ?? this.album,
      quietHours: quietHours ?? this.quietHours,
      quietStartHour: quietStartHour ?? this.quietStartHour,
      quietEndHour: quietEndHour ?? this.quietEndHour,
    );
  }

  bool get anyOn => dailyPick || familyStatus || reactions || events || album;
}

/// 알림 한 쪽. [nextCursor]가 null이면 마지막 쪽이다.
class NotificationPage {
  const NotificationPage({required this.items, this.nextCursor});

  final List<AppNotification> items;
  final String? nextCursor;
}
