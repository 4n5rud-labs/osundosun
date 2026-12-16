import 'memo_models.dart';

/// 가족 메모의 경계. 서버는 /families/{id}/memos. 본문은 서버에서 암호화해 저장한다.
abstract interface class MemoRepository {
  /// 내가 볼 수 있는 메모만. GET .../memos.
  Future<List<Memo>> memos();

  /// GET .../memos/{id}. 볼 수 없거나 없으면 [GoneFailure].
  Future<Memo> memo(String id);

  /// POST .../memos.
  Future<Memo> add(MemoDraft draft);

  /// PUT .../memos/{id}.
  Future<Memo> update(String id, MemoDraft draft);

  /// DELETE .../memos/{id}.
  Future<void> delete(String id);
}
