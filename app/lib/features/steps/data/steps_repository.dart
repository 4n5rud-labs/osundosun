import 'steps_models.dart';

/// 걸음 수는 폰(Health Connect)에서 읽어 서버로 올리고, 가족 합계는 서버에서 받는다.
abstract interface class StepsRepository {
  /// GET .../steps/today.
  Future<StepsToday> today();

  /// GET .../steps/week.
  Future<List<WeekDay>> thisWeek();

  /// GET .../steps/settings.
  Future<StepSettings> settings();

  /// PUT .../steps/settings.
  Future<StepSettings> saveSettings(StepSettings value);
}
