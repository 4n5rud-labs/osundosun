import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/session.dart';
import 'data/api_steps_repository.dart';

import 'data/fake_steps_repository.dart';
import 'data/steps_models.dart';
import 'data/steps_repository.dart';

/// 함께 걷기 리포지토리 바인딩.
/// 쓰는 곳: step_goal_screen.
final stepsRepositoryProvider = Provider<StepsRepository>(
  (ref) => useApi
      ? ApiStepsRepository(ref.watch(apiClientProvider), watchFamilyId(ref))
      : FakeStepsRepository(),
);

/// 오늘 가족 걸음과 여정 위치.
/// 쓰는 곳: step_goal_screen, steps_screen.
final stepsTodayProvider = FutureProvider<StepsToday>(
  (ref) => ref.watch(stepsRepositoryProvider).today(),
);

/// 이번 주 날마다 가족 걸음.
/// 쓰는 곳: steps_screen.
final stepsWeekProvider = FutureProvider<List<WeekDay>>(
  (ref) => ref.watch(stepsRepositoryProvider).thisWeek(),
);

/// 걸음 목표 설정.
/// 쓰는 곳: step_goal_screen.
final stepSettingsProvider = FutureProvider<StepSettings>(
  (ref) => ref.watch(stepsRepositoryProvider).settings(),
);
