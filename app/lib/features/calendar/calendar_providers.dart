import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/session.dart';
import 'data/api_calendar_repository.dart';

import 'package:flutter/painting.dart';

import '../../core/theme/app_colors.dart';
import '../family/data/family_models.dart';
import 'data/calendar_models.dart';
import 'data/calendar_repository.dart';
import 'data/fake_calendar_repository.dart';

/// 캘린더 리포지토리 바인딩.
/// 쓰는 곳: calendar_share_screen, event_detail_screen, event_form_screen.
final calendarRepositoryProvider = Provider<CalendarRepository>(
  (ref) => useApi
      ? ApiCalendarRepository(ref.watch(apiClientProvider), watchFamilyId(ref))
      : FakeCalendarRepository(),
);

typedef YearMonth = ({int year, int month});

/// 한 달의 일정(반복 일정은 날짜마다 펼친 것). 키는 (해, 달).
/// 쓰는 곳: calendar_screen.
final monthEventsProvider =
    FutureProvider.family<List<CalendarEvent>, YearMonth>(
      (ref, ym) => ref
          .watch(calendarRepositoryProvider)
          .eventsInMonth(ym.year, ym.month),
    );

/// 오늘 일정. 홈의 오늘 일정 칸.
/// 쓰는 곳: home_screen.
final todayEventsProvider = FutureProvider<List<CalendarEvent>>(
  (ref) => ref.watch(calendarRepositoryProvider).eventsOn(DateTime.now()),
);

/// 일정 하나. 키는 일정 id.
/// 쓰는 곳: event_detail_screen, event_form_screen.
final eventProvider = FutureProvider.family<CalendarEvent, String>(
  (ref, id) => ref.watch(calendarRepositoryProvider).event(id),
);

/// 내 개인 일정 공유 설정.
/// 쓰는 곳: calendar_share_screen.
final calendarShareProvider = FutureProvider<CalendarShareSettings>(
  (ref) => ref.watch(calendarRepositoryProvider).shareSettings(),
);

/// 일정을 바꾼 뒤 캘린더 관련 화면을 모두 새로 불러온다.
void invalidateCalendar(WidgetRef ref) {
  ref.invalidate(monthEventsProvider);
  ref.invalidate(todayEventsProvider);
  ref.invalidate(eventProvider);
}

/// 일정 색: 가족 일정은 보라, 개인 일정은 그 사람 캐릭터의 진한 색.
Color eventColor(CalendarEvent event, Family family) {
  if (event.isFamily) {
    return AppColors.familyEvent;
  }
  return family.memberById(event.ownerId!).color.strong;
}

/// "가족 일정" 또는 "엄마 일정".
String eventOwnerLabel(CalendarEvent event, Family family) {
  if (event.isFamily) {
    return '가족 일정';
  }
  return '${family.memberById(event.ownerId!).displayName} 일정';
}
