import '../../../core/api/api_client.dart';
import '../../../core/api/json_read.dart';
import '../../../core/api/session.dart';
import '../../../core/util/date_format.dart';
import 'daily_pick_models.dart';
import 'daily_pick_repository.dart';

/// [DailyPickRepository]의 서버 구현. 서버 DailyPickController(/families/{familyId}/daily-pick)와 같다.
/// 날짜는 가족 시간대 기준으로 서버가 정하므로 앱은 "오늘"을 계산하지 않고 서버가 준 date를 쓴다.
class ApiDailyPickRepository implements DailyPickRepository {
  ApiDailyPickRepository(this._api, this._familyId);

  final ApiClient _api;
  final String _familyId;

  String get _path => '/api/v1/families/${requireFamily(_familyId)}/daily-pick';

  @override
  Future<DailyPick> today() async => _today(await _api.getJson('$_path/today'));

  @override
  Future<DailyPick> vote({required String memberId, String? reason}) async =>
      _today(
        await _api.put(
          '$_path/today/vote',
          body: {'memberId': memberId, 'reason': reason},
        ) as Json,
      );

  @override
  Future<PickResult> result(String dateKey) async {
    final body = await _api.getJson('$_path/results/$dateKey');
    return PickResult(
      dateKey: body['date'] as String,
      question: body['question'] as String,
      votes: JsonRead.list(body['votes'])
          .map(
            (vote) => PickVote(
              memberId: vote['memberId'] as String,
              voterIds: JsonRead.strings(vote['voterIds']),
            ),
          )
          .toList(),
      reasons: JsonRead.list(body['reasons'])
          .map(
            (reason) => PickReason(
              voterId: reason['voterId'] as String,
              text: reason['text'] as String,
            ),
          )
          .toList(),
      totalCount: body['totalCount'] as int,
      winnerMonthCount: body['winnerMonthCount'] as int,
    );
  }

  /// 이번 달(폰 날짜 기준)을 묻는다. 자정 근처에 폰과 가족 시간대가 다르면 지난달이 보일 수 있지만, 지난 결과 화면이라 문제 되지 않는다.
  @override
  Future<PickHistory> history() async {
    final now = DateTime.now();
    final month = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final body = await _api.getJson('$_path/history', query: {'month': month});
    return PickHistory(
      monthLabel: '${now.month}월',
      days: body['days'] as int,
      countsByMember: {
        for (final count in JsonRead.list(body['countsByMember']))
          count['memberId'] as String: count['count'] as int,
      },
      entries: JsonRead.list(body['entries']).map((entry) {
        final date = JsonRead.date(entry['date']);
        return PickHistoryEntry(
          dateKey: entry['date'] as String,
          dateLabel: KDate.monthDay(date),
          question: entry['question'] as String,
          winnerId: entry['winnerId'] as String,
          votes: entry['votes'] as int,
        );
      }).toList(),
    );
  }

  static DailyPick _today(Json body) => DailyPick(
    dateKey: body['date'] as String,
    dateLabel: KDate.monthDay(JsonRead.date(body['date'])),
    question: body['question'] as String,
    pickedCount: body['pickedCount'] as int,
    totalCount: body['totalCount'] as int,
    myPickId: body['myPickId'] as String?,
    winnerId: body['winnerId'] as String?,
    winnerVotes: body['winnerVotes'] as int? ?? 0,
    reasonCount: body['reasonCount'] as int? ?? 0,
  );
}
