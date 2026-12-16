import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/widgets.dart';
import '../data/notification_models.dart';
import '../notification_providers.dart';

/// 2-9. 알림 설정. 스위치는 바로 저장한다(되돌릴 수 있는 일이라 묻지 않는다).
class NotificationSettingsScreen extends ConsumerWidget {
  const NotificationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(notificationSettingsProvider);

    Future<void> save(NotificationSettings next) async {
      await ref.read(notificationRepositoryProvider).saveSettings(next);
      ref.invalidate(notificationSettingsProvider);
    }

    return Scaffold(
      appBar: const AppHeader(title: '알림'),
      body: AsyncBody(
        value: settings,
        onRetry: () => ref.invalidate(notificationSettingsProvider),
        builder: (s) => ListView(
          padding: const EdgeInsets.only(top: 8),
          children: [
            SwitchRow(
              title: '오늘의 한 명',
              subtitle: '질문이 열리고 결과가 나오면',
              value: s.dailyPick,
              onChanged: (v) => save(s.copyWith(dailyPick: v)),
            ),
            SwitchRow(
              title: '가족 상태',
              subtitle: '가족이 상태를 바꾸면',
              value: s.familyStatus,
              onChanged: (v) => save(s.copyWith(familyStatus: v)),
            ),
            SwitchRow(
              title: '하트와 한마디',
              subtitle: '내 상태에 반응이 오면',
              value: s.reactions,
              onChanged: (v) => save(s.copyWith(reactions: v)),
            ),
            SwitchRow(
              title: '일정',
              subtitle: '새 일정과 미리 알림',
              value: s.events,
              onChanged: (v) => save(s.copyWith(events: v)),
            ),
            SwitchRow(
              title: '앨범',
              subtitle: '오늘의 한 장만',
              value: s.album,
              onChanged: (v) => save(s.copyWith(album: v)),
            ),
            const SectionBand(margin: EdgeInsets.symmetric(vertical: 8)),
            SwitchRow(
              title: '조용한 시간',
              subtitle: s.quietHours
                  ? '${_hourLabel(s.quietStartHour)}부터 ${_hourLabel(s.quietEndHour)}까지 알림을 보내지 않아요'
                  : '꺼져 있어요',
              value: s.quietHours,
              onChanged: (v) => save(s.copyWith(quietHours: v)),
            ),
          ],
        ),
      ),
    );
  }

  static String _hourLabel(int hour) {
    if (hour == 0) {
      return '자정';
    }
    if (hour < 12) {
      return '아침 $hour시';
    }
    if (hour == 12) {
      return '낮 12시';
    }
    if (hour < 18) {
      return '오후 ${hour - 12}시';
    }
    return '밤 ${hour - 12}시';
  }
}
