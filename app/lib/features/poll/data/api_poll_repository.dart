import '../../../core/api/api_client.dart';
import '../../../core/api/json_read.dart';
import '../../../core/api/session.dart';
import 'poll_models.dart';
import 'poll_repository.dart';

/// [PollRepository]의 서버 구현. 서버 PollController(/families/{familyId}/polls)와 같다.
/// 표를 바꾸는 요청은 모두 바뀐 투표 전체(PollResponse)를 돌려주므로 화면은 다시 불러오지 않아도 된다.
class ApiPollRepository implements PollRepository {
  ApiPollRepository(this._api, this._familyId);

  final ApiClient _api;
  final String _familyId;

  String get _path => '/api/v1/families/${requireFamily(_familyId)}/polls';

  @override
  Future<List<Poll>> polls() async {
    final body = await _api.getJson(_path);
    return JsonRead.list(body['polls']).map(_poll).toList();
  }

  @override
  Future<Poll> poll(String id) async => _poll(await _api.getJson('$_path/$id'));

  @override
  Future<Poll> create(PollDraft draft) async {
    final body = await _api.post(
      _path,
      body: {
        'question': draft.question,
        'options': draft.options,
        'multiple': draft.multiple,
        'allowAdd': draft.allowAdd,
        'deadline': draft.deadline == null
            ? null
            : JsonWrite.instant(draft.deadline!),
      },
    );
    return _poll(body as Json);
  }

  /// PUT으로 내 표 전체를 바꾼다. 빈 목록이면 표를 거둔다(서버 VoteRequest 규칙).
  @override
  Future<Poll> vote(String pollId, Set<String> optionIds) async => _poll(
    await _api.put(
      '$_path/$pollId/votes',
      body: {'optionIds': optionIds.toList()},
    ) as Json,
  );

  @override
  Future<Poll> addOption(String pollId, String label) async => _poll(
    await _api.post('$_path/$pollId/options', body: {'label': label}) as Json,
  );

  /// 서버는 알림을 보낸 사람 목록을 돌려주지만 화면은 "알렸어요" 한 줄만 보여 주므로 버린다.
  @override
  Future<void> nudge(String pollId) => _api.post('$_path/$pollId/nudge');

  @override
  Future<Poll> close(String pollId) async =>
      _poll(await _api.post('$_path/$pollId/close') as Json);

  @override
  Future<Poll> decide(String pollId, String optionId) async => _poll(
    await _api.post('$_path/$pollId/decide', body: {'optionId': optionId})
        as Json,
  );

  @override
  Future<void> delete(String pollId) => _api.delete('$_path/$pollId');

  static Poll _poll(Json body) => Poll(
    id: body['id'] as String,
    question: body['question'] as String,
    options: JsonRead.list(body['options'])
        .map(
          (option) => PollOption(
            id: option['id'] as String,
            label: option['label'] as String,
            voterIds: JsonRead.strings(option['voterIds']),
            addedById: option['addedById'] as String?,
          ),
        )
        .toList(),
    multiple: body['multiple'] as bool,
    allowAdd: body['allowAdd'] as bool,
    createdById: body['createdById'] as String,
    memberIds: JsonRead.strings(body['memberIds']),
    deadline: JsonRead.instantOrNull(body['deadline']),
    closed: body['closed'] as bool,
    decidedOptionId: body['decidedOptionId'] as String?,
  );
}
