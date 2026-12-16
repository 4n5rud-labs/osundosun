import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/session.dart';
import 'data/api_daily_pick_repository.dart';

import 'data/daily_pick_models.dart';
import 'data/daily_pick_repository.dart';
import 'data/fake_daily_pick_repository.dart';

/// 오늘의 한 명 리포지토리 바인딩.
/// 쓰는 곳: daily_pick_screen.
final dailyPickRepositoryProvider = Provider<DailyPickRepository>(
  (ref) => useApi
      ? ApiDailyPickRepository(ref.watch(apiClientProvider), watchFamilyId(ref))
      : FakeDailyPickRepository(),
);

/// 오늘의 질문과 내 선택. 내가 고르기 전에는 결과가 비어 있다(서버도 PICK_RESULT_LOCKED로 막는다).
/// 쓰는 곳: daily_pick_screen, home_screen.
final todayPickProvider = FutureProvider<DailyPick>(
  (ref) => ref.watch(dailyPickRepositoryProvider).today(),
);

/// 그날의 결과. 키는 날짜 문자열(2026-11-04).
/// 쓰는 곳: daily_pick_result_screen.
final pickResultProvider = FutureProvider.family<PickResult, String>(
  (ref, dateKey) => ref.watch(dailyPickRepositoryProvider).result(dateKey),
);

/// 지난 결과 모음.
/// 쓰는 곳: pick_history_screen.
final pickHistoryProvider = FutureProvider<PickHistory>(
  (ref) => ref.watch(dailyPickRepositoryProvider).history(),
);
