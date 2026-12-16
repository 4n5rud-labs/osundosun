import '../../../core/api/api_client.dart';
import '../../../core/api/json_read.dart';
import '../../../core/api/session.dart';
import '../../../core/util/date_format.dart';
import 'calendar_models.dart';
import 'calendar_repository.dart';

/// [CalendarRepository]의 서버 구현. 서버 CalendarController와 같다.
/// - 가족 일정: /families/{familyId}/events
/// - 내 일정 공유 설정: /me/calendar-share (가족과 상관없이 내 것)
///
/// 폰 캘린더의 일정을 올리는 동기화(PUT /me/calendar-share/events)는 아직 붙이지 않았다.
/// 폰 캘린더를 읽는 플러그인과 권한이 필요해서다. 그 전까지 공유 설정은 저장되지만 개인 일정은 올라가지 않는다.
class ApiCalendarRepository implements CalendarRepository {
  ApiCalendarRepository(this._api, this._familyId);

  final ApiClient _api;
  final String _familyId;

  String get _path => '/api/v1/families/${requireFamily(_familyId)}/events';
  static const _sharePath = '/api/v1/me/calendar-share';

  /// 그달 1일부터 말일까지(양끝 포함). 서버 한도 62일 안이다.
  @override
  Future<List<CalendarEvent>> eventsInMonth(int year, int month) =>
      _range(DateTime(year, month), DateTime(year, month + 1, 0));

  @override
  Future<List<CalendarEvent>> eventsOn(DateTime day) => _range(day, day);

  Future<List<CalendarEvent>> _range(DateTime from, DateTime to) async {
    final body = await _api.getJson(
      _path,
      query: {'from': JsonWrite.date(from), 'to': JsonWrite.date(to)},
    );
    final now = DateTime.now();
    return JsonRead.list(body['events'])
        .map((event) => _event(event, now))
        .toList();
  }

  @override
  Future<CalendarEvent> event(String id) async =>
      _event(await _api.getJson('$_path/$id'), DateTime.now());

  @override
  Future<CalendarEvent> create(EventDraft draft) async => _event(
    await _api.post(_path, body: _body(draft)) as Json,
    DateTime.now(),
  );

  @override
  Future<CalendarEvent> update(String id, EventDraft draft) async => _event(
    await _api.put('$_path/$id', body: _body(draft)) as Json,
    DateTime.now(),
  );

  @override
  Future<void> delete(String id) => _api.delete('$_path/$id');

  @override
  Future<CalendarEvent> addComment(String id, String text) async => _event(
    await _api.post('$_path/$id/comments', body: {'body': text}) as Json,
    DateTime.now(),
  );

  @override
  Future<CalendarEvent> setMyAttendance(String id, AttendState state) async =>
      _event(
        await _api.put(
          '$_path/$id/attendance',
          body: {'state': JsonWrite.enumName(state)},
        ) as Json,
        DateTime.now(),
      );

  @override
  Future<CalendarShareSettings> shareSettings() async =>
      _share(await _api.getJson(_sharePath));

  @override
  Future<CalendarShareSettings> saveShareSettings(
    CalendarShareSettings value,
  ) async {
    final body = await _api.put(
      _sharePath,
      body: {
        'visibility': JsonWrite.enumName(value.visibility),
        'calendars': value.calendars
            .map(
              (calendar) => {
                'deviceCalendarId': calendar.id,
                'name': calendar.name,
                'source': calendar.source,
                'shared': calendar.shared,
              },
            )
            .toList(),
      },
    );
    return _share(body as Json);
  }

  static Json _body(EventDraft draft) => {
    'title': draft.title,
    'start': JsonWrite.offsetDateTime(draft.start),
    'end': draft.end == null ? null : JsonWrite.offsetDateTime(draft.end!),
    'allDay': draft.allDay,
    'location': draft.location,
    'repeat': JsonWrite.enumName(draft.repeat),
    'reminders': draft.reminders.map(JsonWrite.enumName).toList(),
    'attendeeIds': draft.attendeeIds,
  };

  /// 반복 일정은 회차마다 같은 id로 여러 번 온다. 화면은 날짜로 묶어 그리므로 그대로 둔다.
  /// 위시리스트가 걸린 일정(hasWishlist)은 서버 일정에 없다. 생신은 기념일에서 온다.
  static CalendarEvent _event(Json body, DateTime now) => CalendarEvent(
    id: body['id'] as String,
    title: body['title'] as String? ?? '',
    start: JsonRead.instant(body['start']),
    end: JsonRead.instantOrNull(body['end']),
    allDay: body['allDay'] as bool,
    ownerId: body['ownerId'] as String?,
    location: body['location'] as String?,
    repeat: JsonRead.enumOf(RepeatRule.values, body['repeat']),
    reminders: (body['reminders'] as List? ?? const [])
        .map((reminder) => JsonRead.enumOf(Reminder.values, reminder))
        .toList(),
    attendance: JsonRead.list(body['attendance'])
        .map(
          (attendance) => Attendance(
            memberId: attendance['memberId'] as String,
            state: JsonRead.enumOf(AttendState.values, attendance['state']),
          ),
        )
        .toList(),
    comments: JsonRead.list(body['comments'])
        .map(
          (comment) => EventComment(
            authorId: comment['authorId'] as String,
            text: comment['body'] as String,
            timeLabel: KDate.ago(JsonRead.instant(comment['createdAt']), now),
          ),
        )
        .toList(),
    busyOnly: body['busyOnly'] as bool? ?? false,
  );

  static CalendarShareSettings _share(Json body) => CalendarShareSettings(
    visibility: JsonRead.enumOf(ShareVisibility.values, body['visibility']),
    calendars: JsonRead.list(body['calendars'])
        .map(
          (calendar) => LinkedCalendar(
            id: calendar['deviceCalendarId'] as String,
            name: calendar['name'] as String,
            source: calendar['source'] as String? ?? '',
            shared: calendar['shared'] as bool,
          ),
        )
        .toList(),
  );
}
