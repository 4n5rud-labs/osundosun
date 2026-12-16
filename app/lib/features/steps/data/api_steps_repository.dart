import '../../../core/api/api_client.dart';
import '../../../core/api/json_read.dart';
import '../../../core/api/session.dart';
import '../../../core/util/date_format.dart';
import 'steps_models.dart';
import 'steps_repository.dart';

/// [StepsRepository]의 서버 구현. 서버 StepsController(/families/{familyId}/steps/...)와 같다.
/// 내 걸음을 올리는 일(PUT /me/steps)은 화면이 아니라 StepsSync가 한다.
class ApiStepsRepository implements StepsRepository {
  ApiStepsRepository(this._api, this._familyId);

  final ApiClient _api;
  final String _familyId;

  String get _path => '/api/v1/families/${requireFamily(_familyId)}/steps';

  /// 걸음을 나누지 않기로 한 사람은 서버가 빼고 준다.
  @override
  Future<StepsToday> today() async {
    final body = await _api.getJson('$_path/today');
    final journey = body['journey'] as Json;
    return StepsToday(
      goal: body['goal'] as int,
      byMember: {
        for (final member in JsonRead.list(body['members']))
          member['userId'] as String: member['steps'] as int,
      },
      journey: Journey(
        from: journey['from'] as String,
        to: journey['to'] as String,
        ratio: (journey['ratio'] as num).toDouble(),
      ),
    );
  }

  /// 화면은 요일 글자("월")만 쓴다. 서버가 이번 주 월요일부터 오늘까지 준다.
  @override
  Future<List<WeekDay>> thisWeek() async {
    final body = await _api.getJson('$_path/week');
    return JsonRead.list(body['days']).map((day) {
      final date = JsonRead.date(day['day']);
      return WeekDay(
        label: KDate.weekdays[date.weekday - 1],
        total: (day['total'] as num).toInt(),
        reached: day['reached'] as bool,
      );
    }).toList();
  }

  @override
  Future<StepSettings> settings() async =>
      _settings(await _api.getJson('$_path/settings'));

  @override
  Future<StepSettings> saveSettings(StepSettings value) async => _settings(
    await _api.put(
      '$_path/settings',
      body: {
        'goal': value.goal,
        'shareMine': value.shareMine,
        'notifyGoal': value.notifyGoal,
        'eveningSummary': value.eveningSummary,
      },
    ) as Json,
  );

  static StepSettings _settings(Json body) => StepSettings(
    goal: body['goal'] as int,
    shareMine: body['shareMine'] as bool,
    notifyGoal: body['notifyGoal'] as bool,
    eveningSummary: body['eveningSummary'] as bool,
  );
}
