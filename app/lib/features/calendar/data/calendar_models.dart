/// 반복 규칙. 서버 RepeatRule(NONE, WEEKLY, MONTHLY, YEARLY)과 같다.
enum RepeatRule {
  none('반복 안 함'),
  weekly('매주'),
  monthly('매달'),
  yearly('매년');

  const RepeatRule(this.label);

  final String label;
}

/// 미리 알림 시점. 여러 개 고를 수 있다.
enum Reminder {
  atTime('정각에'),
  threeHours('3시간 전'),
  dayBefore('하루 전'),
  weekBefore('일주일 전');

  const Reminder(this.label);

  final String label;
}

/// 일정 참석 여부.
enum AttendState {
  going('참석'),
  late('늦게 가요'),
  notGoing('못 가요'),
  unknown('아직 몰라요');

  const AttendState(this.label);

  final String label;
}

/// 한 사람의 참석 여부.
class Attendance {
  const Attendance({required this.memberId, required this.state});

  final String memberId;
  final AttendState state;
}

/// 일정 댓글.
class EventComment {
  const EventComment({
    required this.authorId,
    required this.text,
    required this.timeLabel,
  });

  final String authorId;
  final String text;
  final String timeLabel;
}

/// 캘린더 일정. [ownerId]가 null이면 가족 일정, 아니면 그 사람의 개인 일정(공유된 것).
class CalendarEvent {
  const CalendarEvent({
    required this.id,
    required this.title,
    required this.start,
    this.end,
    this.allDay = false,
    this.ownerId,
    this.location,
    this.repeat = RepeatRule.none,
    this.reminders = const [],
    this.attendance = const [],
    this.comments = const [],
    this.hasWishlist = false,
    this.busyOnly = false,
  });

  final String id;
  final String title;
  final DateTime start;
  final DateTime? end;
  final bool allDay;
  final String? ownerId;
  final String? location;
  final RepeatRule repeat;
  final List<Reminder> reminders;
  final List<Attendance> attendance;
  final List<EventComment> comments;

  /// 생신처럼 위시리스트가 걸린 일정.
  final bool hasWishlist;

  /// 내 일정 공유에서 "바쁜 시간만"으로 공유된 일정. 제목 대신 "바빠요"가 보인다.
  final bool busyOnly;

  bool get isFamily => ownerId == null;

  CalendarEvent copyWith({
    String? title,
    DateTime? start,
    DateTime? end,
    bool? allDay,
    String? location,
    RepeatRule? repeat,
    List<Reminder>? reminders,
    List<Attendance>? attendance,
    List<EventComment>? comments,
  }) {
    return CalendarEvent(
      id: id,
      title: title ?? this.title,
      start: start ?? this.start,
      end: end ?? this.end,
      allDay: allDay ?? this.allDay,
      ownerId: ownerId,
      location: location ?? this.location,
      repeat: repeat ?? this.repeat,
      reminders: reminders ?? this.reminders,
      attendance: attendance ?? this.attendance,
      comments: comments ?? this.comments,
      hasWishlist: hasWishlist,
      busyOnly: busyOnly,
    );
  }
}

/// 일정 추가와 고치기 화면이 함께 쓰는 입력값.
class EventDraft {
  const EventDraft({
    required this.title,
    required this.start,
    this.end,
    this.allDay = false,
    this.location,
    this.repeat = RepeatRule.none,
    this.reminders = const [Reminder.dayBefore],
    this.attendeeIds = const [],
  });

  final String title;
  final DateTime start;
  final DateTime? end;
  final bool allDay;
  final String? location;
  final RepeatRule repeat;
  final List<Reminder> reminders;
  final List<String> attendeeIds;
}

/// 내 일정 공유 설정.
enum ShareVisibility {
  titles('제목까지 보여주기', '"치과 예약 오후 3시"'),
  busyOnly('바쁜 시간만 보여주기', '"민준 바빠요 오후 3시"');

  const ShareVisibility(this.label, this.example);

  final String label;
  final String example;
}

/// 폰에 있는 캘린더 하나(구글, 삼성 등)와 가족에게 공유하는지.
class LinkedCalendar {
  const LinkedCalendar({
    required this.id,
    required this.name,
    required this.source,
    required this.shared,
  });

  final String id;
  final String name;
  final String source;
  final bool shared;

  LinkedCalendar withShared(bool value) =>
      LinkedCalendar(id: id, name: name, source: source, shared: value);
}

/// 내 개인 일정 공유 설정 전체.
class CalendarShareSettings {
  const CalendarShareSettings({
    required this.calendars,
    required this.visibility,
  });

  final List<LinkedCalendar> calendars;
  final ShareVisibility visibility;
}
