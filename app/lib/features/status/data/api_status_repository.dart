import '../../../core/api/api_client.dart';
import '../../../core/api/json_read.dart';
import '../../../core/api/session.dart';
import '../../../core/util/date_format.dart';
import 'status_models.dart';
import 'status_repository.dart';

/// [StatusRepository]의 서버 구현. 서버 StatusController와 같다.
/// 내 상태는 /me/status(사람에 붙어 내 모든 가족에 보인다), 가족 상태와 하트, 한마디는 /families/{familyId}/statuses.
class ApiStatusRepository implements StatusRepository {
  ApiStatusRepository(this._api, this._familyId);

  final ApiClient _api;
  final String _familyId;

  String get _path => '/api/v1/families/${requireFamily(_familyId)}/statuses';

  /// 나를 맨 앞에 둔다(인터페이스 약속). 서버 순서는 가입 순서라 여기서 다시 줄 세운다.
  @override
  Future<List<MemberStatus>> familyStatuses() async {
    final body = await _api.getJson(_path);
    final now = DateTime.now();
    final statuses = JsonRead.list(body['statuses']);
    final mine = statuses.where((status) => status['me'] == true);
    final others = statuses.where((status) => status['me'] != true);
    return [...mine, ...others].map((status) => _status(status, now)).toList();
  }

  @override
  Future<MemberStatus> updateMyStatus({
    required List<StatusOption> options,
    required StatusDuration duration,
    String? note,
  }) async {
    final body = await _api.put(
      '/api/v1/me/status',
      body: {
        'options': options.map(JsonWrite.enumName).toList(),
        'duration': JsonWrite.enumName(duration),
        'note': note,
      },
    );
    return _status(body as Json, DateTime.now());
  }

  @override
  Future<void> sendHeart(String memberId) =>
      _api.post('$_path/$memberId/heart');

  @override
  Future<void> sendQuickReply(String memberId, String text) =>
      _api.post('$_path/$memberId/reply', body: {'text': text});

  /// 만료 시각이 지난 상태는 서버가 지우기 전이라도 없는 것으로 보인다.
  static MemberStatus _status(Json body, DateTime now) {
    final expiresAt = JsonRead.instantOrNull(body['expiresAt']);
    final expired = expiresAt != null && expiresAt.isBefore(now);
    final options = expired
        ? <StatusOption>[]
        : (body['options'] as List? ?? const [])
              .map((option) => JsonRead.enumOf(StatusOption.values, option))
              .toList();
    final updatedAt = JsonRead.instantOrNull(body['updatedAt']);
    return MemberStatus(
      memberId: body['memberId'] as String,
      options: options,
      updatedLabel: updatedAt == null ? '' : KDate.ago(updatedAt, now),
      note: expired ? null : body['note'] as String?,
      quickReplies: quickRepliesFor(options),
      duration: JsonRead.enumOf(
        StatusDuration.values,
        body['duration'],
        fallback: StatusDuration.today,
      ),
    );
  }

  /// 상태에 맞춰 보여 줄 한마디. 서버는 모르는 값이라 앱이 정한다(문구를 고치려고 서버를 배포하지 않게).
  /// 쓰는 곳: 지금 우리 가족 화면의 한마디 버튼.
  static List<String> quickRepliesFor(List<StatusOption> options) {
    const byOption = {
      StatusOption.sick: '괜찮아요?',
      StatusOption.hospital: '결과 알려줘요',
      StatusOption.tired: '푹 쉬어요',
      StatusOption.traveling: '조심히 다녀와요',
      StatusOption.exercising: '힘내요',
      StatusOption.working: '수고 많아요',
      StatusOption.studying: '힘내요',
    };
    return options
        .map((option) => byOption[option])
        .whereType<String>()
        .toSet()
        .take(2)
        .toList();
  }
}
