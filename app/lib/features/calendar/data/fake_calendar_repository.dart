import '../../../core/data/app_failure.dart';
import '../../../core/data/fake_latency.dart';
import '../../../core/util/date_format.dart';
import '../../family/data/fake_family_repository.dart';
import 'calendar_models.dart';
import 'calendar_repository.dart';

/// 서버 연결 전까지 쓰는 메모리 속 가짜 CalendarRepository. 화면 테스트(screens_smoke_test)와 개발 중 화면 확인에 쓴다.
/// 모든 메서드는 fakeLatency로 짧게 기다려 실제 네트워크처럼 불러오는 중 화면이 보이게 한다. 앱을 끄면 바뀐 내용은 사라진다.
/// API 구현이 생기면 calendar의 *_providers.dart에서 이 클래스 대신 그것을 돌려주고, 이 파일은 테스트용으로 남긴다.
class FakeCalendarRepository implements CalendarRepository {
  FakeCalendarRepository() {
    final today = KDate.dateOnly(DateTime.now());
    DateTime at(int dayOffset, int hour, [int minute = 0]) =>
        today.add(Duration(days: dayOffset, hours: hour, minutes: minute));

    const mom = FakeFamilyRepository.momId;
    const dad = FakeFamilyRepository.dadId;
    const me = FakeFamilyRepository.meId;
    const sister = FakeFamilyRepository.sisterId;
    const everyone = [mom, dad, me, sister];

    _events.addAll([
      CalendarEvent(
        id: 'e-dad-checkup',
        title: '아빠 병원 정기검진',
        start: at(0, 10),
        ownerId: dad,
        location: '서울숲내과',
        reminders: const [Reminder.dayBefore],
      ),
      CalendarEvent(
        id: 'e-dad-birthday',
        title: '아빠 생신 저녁',
        start: at(0, 18, 30),
        end: at(0, 20, 30),
        location: '본가 근처 한정식집',
        repeat: RepeatRule.yearly,
        reminders: const [Reminder.dayBefore, Reminder.threeHours],
        hasWishlist: true,
        attendance: const [
          Attendance(memberId: mom, state: AttendState.going),
          Attendance(memberId: dad, state: AttendState.going),
          Attendance(memberId: me, state: AttendState.going),
          Attendance(memberId: sister, state: AttendState.late),
        ],
        comments: const [
          EventComment(
            authorId: sister,
            text: '퇴근하고 7시쯤 도착해요',
            timeLabel: '어제',
          ),
          EventComment(authorId: mom, text: '케이크는 내가 준비할게', timeLabel: '어제'),
        ],
      ),
      CalendarEvent(
        id: 'e-mom-checkup',
        title: '엄마 병원 정기검진',
        start: at(-11, 14),
        ownerId: mom,
      ),
      CalendarEvent(
        id: 'e-kimjang',
        title: '김장하는 날',
        start: at(-17, 9),
        attendance: [
          for (final id in everyone)
            Attendance(memberId: id, state: AttendState.going),
        ],
      ),
      CalendarEvent(
        id: 'e-sister-exam',
        title: '동생 시험',
        start: at(3, 9),
        ownerId: sister,
        allDay: true,
      ),
      CalendarEvent(
        id: 'e-me-busy',
        title: '바빠요',
        start: at(2, 15),
        ownerId: me,
        busyOnly: true,
      ),
      CalendarEvent(
        id: 'e-family-dinner',
        title: '가족 외식',
        start: at(5, 18),
        attendance: [
          for (final id in everyone)
            Attendance(memberId: id, state: AttendState.unknown),
        ],
      ),
      CalendarEvent(
        id: 'e-dad-hiking',
        title: '아빠 산악회',
        start: at(-5, 7),
        ownerId: dad,
      ),
      CalendarEvent(
        id: 'e-me-trip',
        title: '출장',
        start: at(-2, 8),
        ownerId: me,
      ),
    ]);
  }

  final List<CalendarEvent> _events = [];
  int _seq = 0;
  CalendarShareSettings _share = const CalendarShareSettings(
    calendars: [
      LinkedCalendar(id: 'c1', name: '개인', source: '구글 캘린더', shared: true),
      LinkedCalendar(id: 'c2', name: '회사', source: '아웃룩', shared: true),
      LinkedCalendar(id: 'c3', name: '운동', source: '구글 캘린더', shared: false),
    ],
    visibility: ShareVisibility.busyOnly,
  );

  List<CalendarEvent> _sorted(Iterable<CalendarEvent> events) =>
      events.toList()..sort((a, b) => a.start.compareTo(b.start));

  @override
  Future<List<CalendarEvent>> eventsInMonth(int year, int month) => fakeLatency(
    () => _sorted(
      _events.where((e) => e.start.year == year && e.start.month == month),
    ),
  );

  @override
  Future<List<CalendarEvent>> eventsOn(DateTime day) => fakeLatency(
    () => _sorted(_events.where((e) => KDate.sameDay(e.start, day))),
  );

  CalendarEvent _find(String id) {
    final found = _events.where((e) => e.id == id).firstOrNull;
    if (found == null) {
      throw const GoneFailure(what: GoneWhat.event);
    }
    return found;
  }

  void _replace(CalendarEvent next) {
    final index = _events.indexWhere((e) => e.id == next.id);
    _events[index] = next;
  }

  @override
  Future<CalendarEvent> event(String id) => fakeLatency(() => _find(id));

  @override
  Future<CalendarEvent> create(EventDraft draft) => fakeLatency(() {
    final created = CalendarEvent(
      id: 'e-new-${_seq++}',
      title: draft.title,
      start: draft.start,
      end: draft.end,
      allDay: draft.allDay,
      location: draft.location,
      repeat: draft.repeat,
      reminders: draft.reminders,
      attendance: draft.attendeeIds
          .map((id) => Attendance(memberId: id, state: AttendState.unknown))
          .toList(),
    );
    _events.add(created);
    return created;
  });

  @override
  Future<CalendarEvent> update(String id, EventDraft draft) => fakeLatency(() {
    final current = _find(id);
    final keep = {for (final a in current.attendance) a.memberId: a.state};
    final next = current.copyWith(
      title: draft.title,
      start: draft.start,
      end: draft.end,
      allDay: draft.allDay,
      location: draft.location,
      repeat: draft.repeat,
      reminders: draft.reminders,
      attendance: draft.attendeeIds
          .map(
            (id) => Attendance(
              memberId: id,
              state: keep[id] ?? AttendState.unknown,
            ),
          )
          .toList(),
    );
    _replace(next);
    return next;
  });

  @override
  Future<void> delete(String id) =>
      fakeLatency(() => _events.removeWhere((e) => e.id == id));

  @override
  Future<CalendarEvent> addComment(String id, String text) => fakeLatency(() {
    final current = _find(id);
    final next = current.copyWith(
      comments: [
        ...current.comments,
        EventComment(
          authorId: FakeFamilyRepository.meId,
          text: text,
          timeLabel: '방금',
        ),
      ],
    );
    _replace(next);
    return next;
  });

  @override
  Future<CalendarEvent> setMyAttendance(String id, AttendState state) =>
      fakeLatency(() {
        final current = _find(id);
        final next = current.copyWith(
          attendance: current.attendance
              .map(
                (a) => a.memberId == FakeFamilyRepository.meId
                    ? Attendance(memberId: a.memberId, state: state)
                    : a,
              )
              .toList(),
        );
        _replace(next);
        return next;
      });

  @override
  Future<CalendarShareSettings> shareSettings() => fakeLatency(() => _share);

  @override
  Future<CalendarShareSettings> saveShareSettings(
    CalendarShareSettings value,
  ) => fakeLatency(() => _share = value);
}
