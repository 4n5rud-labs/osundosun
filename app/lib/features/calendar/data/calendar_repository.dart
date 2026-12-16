import 'calendar_models.dart';

/// 캘린더의 경계. 서버는 /families/{id}/events와 /me/calendar-share.
abstract interface class CalendarRepository {
  /// 그 달에 걸친 일정 전체(가족 일정과 공유된 개인 일정). GET .../events?from=&to=(최대 62일). 반복 일정은 서버가 날짜마다 펼쳐 준다.
  Future<List<CalendarEvent>> eventsInMonth(int year, int month);

  /// 하루의 일정. 홈의 오늘 일정 칸.
  Future<List<CalendarEvent>> eventsOn(DateTime day);

  /// 없으면 [GoneFailure].
  Future<CalendarEvent> event(String id);

  /// POST .../events.
  Future<CalendarEvent> create(EventDraft draft);

  /// PUT .../events/{id}.
  Future<CalendarEvent> update(String id, EventDraft draft);

  /// DELETE .../events/{id}.
  Future<void> delete(String id);

  /// POST .../events/{id}/comments.
  Future<CalendarEvent> addComment(String id, String text);

  /// 갈게요, 못 가요. PUT .../events/{id}/attendance.
  Future<CalendarEvent> setMyAttendance(String id, AttendState state);

  /// GET /me/calendar-share.
  Future<CalendarShareSettings> shareSettings();

  /// PUT /me/calendar-share.
  Future<CalendarShareSettings> saveShareSettings(CalendarShareSettings value);
}
