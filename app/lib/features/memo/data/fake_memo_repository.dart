import '../../../core/data/app_failure.dart';
import '../../../core/data/fake_latency.dart';
import '../../family/data/fake_family_repository.dart';
import 'memo_models.dart';
import 'memo_repository.dart';

/// 서버 연결 전까지 쓰는 메모리 속 가짜 MemoRepository. 화면 테스트(screens_smoke_test)와 개발 중 화면 확인에 쓴다.
/// 모든 메서드는 fakeLatency로 짧게 기다려 실제 네트워크처럼 불러오는 중 화면이 보이게 한다. 앱을 끄면 바뀐 내용은 사라진다.
/// API 구현이 생기면 memo의 *_providers.dart에서 이 클래스 대신 그것을 돌려주고, 이 파일은 테스트용으로 남긴다.
class FakeMemoRepository implements MemoRepository {
  final _memos = <Memo>[
    Memo(
      id: 'memo-door',
      category: MemoCategory.home,
      title: '본가 현관 비밀번호',
      content: '비밀번호: 2580*',
      locked: true,
      audienceIds: const [],
      updatedById: FakeFamilyRepository.dadId,
      updatedAt: DateTime(2026, 10, 2),
    ),
    Memo(
      id: 'memo-wifi',
      category: MemoCategory.home,
      title: '본가 와이파이',
      content: '이름: KimFamily_5G\n비밀번호: sunja0412\n공유기는 거실 TV 옆에 있어요.',
      locked: false,
      audienceIds: const [],
      updatedById: FakeFamilyRepository.meId,
      updatedAt: DateTime(2026, 9, 14),
    ),
    Memo(
      id: 'memo-clinic',
      category: MemoCategory.health,
      title: '엄마 다니는 내과',
      content: '전화: 02-555-0192\n서울숲 내과, 화요일 오후는 쉬어요.',
      locked: false,
      audienceIds: const [],
      updatedById: FakeFamilyRepository.momId,
      updatedAt: DateTime(2026, 10, 20),
    ),
    Memo(
      id: 'memo-pills',
      category: MemoCategory.health,
      title: '아빠 드시는 약',
      content: '혈압약은 아침 식후에 한 알.\n유산균은 자기 전에 드세요.',
      locked: false,
      audienceIds: const [],
      updatedById: FakeFamilyRepository.sisterId,
      updatedAt: DateTime(2026, 10, 11),
    ),
    Memo(
      id: 'memo-insurance',
      category: MemoCategory.money,
      title: '엄마 실손보험',
      content: '보험사: 한빛손해보험\n증권 번호: 2019-03-114872\n상담: 1588-0000',
      locked: true,
      audienceIds: [FakeFamilyRepository.momId, FakeFamilyRepository.meId],
      updatedById: FakeFamilyRepository.meId,
      updatedAt: DateTime(2026, 8, 30),
    ),
    Memo(
      id: 'memo-uncle',
      category: MemoCategory.contact,
      title: '큰외삼촌',
      content: '전화: 010-4821-7730',
      locked: false,
      audienceIds: const [],
      updatedById: FakeFamilyRepository.momId,
      updatedAt: DateTime(2026, 7, 5),
    ),
  ];
  var _seq = 0;

  @override
  Future<List<Memo>> memos() => fakeLatency(
    () => [..._memos]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt)),
  );

  @override
  Future<Memo> memo(String id) => fakeLatency(() {
    final found = _memos.where((memo) => memo.id == id).firstOrNull;
    if (found == null) {
      throw const GoneFailure(what: GoneWhat.memo);
    }
    return found;
  });

  @override
  Future<Memo> add(MemoDraft draft) => fakeLatency(() {
    final memo = _fromDraft('memo-new-${_seq++}', draft);
    _memos.add(memo);
    return memo;
  });

  @override
  Future<Memo> update(String id, MemoDraft draft) => fakeLatency(() {
    final memo = _fromDraft(id, draft);
    final index = _memos.indexWhere((item) => item.id == id);
    _memos[index] = memo;
    return memo;
  });

  @override
  Future<void> delete(String id) =>
      fakeLatency(() => _memos.removeWhere((memo) => memo.id == id));

  Memo _fromDraft(String id, MemoDraft draft) => Memo(
    id: id,
    category: draft.category,
    title: draft.title,
    content: draft.content,
    locked: draft.locked,
    audienceIds: draft.audienceIds,
    updatedById: FakeFamilyRepository.meId,
    updatedAt: DateTime.now(),
  );
}
