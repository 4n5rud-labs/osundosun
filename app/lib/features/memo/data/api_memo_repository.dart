import '../../../core/api/api_client.dart';
import '../../../core/api/json_read.dart';
import '../../../core/api/session.dart';
import 'memo_models.dart';
import 'memo_repository.dart';

/// [MemoRepository]의 서버 구현. 서버 MemoController(/families/{familyId}/memos)와 같다.
/// 본문 암호화는 서버가 하므로 앱은 평문을 주고받는다(HTTPS 위에서).
class ApiMemoRepository implements MemoRepository {
  ApiMemoRepository(this._api, this._familyId);

  final ApiClient _api;
  final String _familyId;

  String get _path => '/api/v1/families/${requireFamily(_familyId)}/memos';

  @override
  Future<List<Memo>> memos() async {
    final body = await _api.getJson(_path);
    return JsonRead.list(body['memos']).map(_memo).toList();
  }

  @override
  Future<Memo> memo(String id) async => _memo(await _api.getJson('$_path/$id'));

  @override
  Future<Memo> add(MemoDraft draft) async =>
      _memo(await _api.post(_path, body: _body(draft)) as Json);

  @override
  Future<Memo> update(String id, MemoDraft draft) async =>
      _memo(await _api.put('$_path/$id', body: _body(draft)) as Json);

  @override
  Future<void> delete(String id) => _api.delete('$_path/$id');

  static Json _body(MemoDraft draft) => {
    'category': JsonWrite.enumName(draft.category),
    'title': draft.title,
    'content': draft.content,
    'locked': draft.locked,
    'audienceIds': draft.audienceIds,
  };

  static Memo _memo(Json body) => Memo(
    id: body['id'] as String,
    category: JsonRead.enumOf(MemoCategory.values, body['category']),
    title: body['title'] as String,
    content: body['content'] as String,
    locked: body['locked'] as bool,
    audienceIds: JsonRead.strings(body['audienceIds']),
    updatedById: body['updatedById'] as String,
    updatedAt: JsonRead.instant(body['updatedAt']),
  );
}
