import 'daily_pick_models.dart';

/// 오늘의 한 명의 경계. 서버는 /families/{id}/daily-pick.
abstract interface class DailyPickRepository {
  /// 오늘 질문과 내 선택. GET .../daily-pick/today. 질문은 가족 시간대 자정에 바뀐다.
  Future<DailyPick> today();

  /// 고르거나 바꾼다. PUT .../daily-pick/today/vote. 고른 뒤에야 결과가 열린다.
  Future<DailyPick> vote({required String memberId, String? reason});

  /// 그날 결과. GET .../daily-pick/results/{date}. 내가 그날 고르지 않았으면 403 PICK_RESULT_LOCKED.
  Future<PickResult> result(String dateKey);

  /// 지난 결과. GET .../daily-pick/history?month=.
  Future<PickHistory> history();
}
