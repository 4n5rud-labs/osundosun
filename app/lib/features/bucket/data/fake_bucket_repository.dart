import '../../../core/data/app_failure.dart';
import '../../../core/data/fake_latency.dart';
import '../../family/data/fake_family_repository.dart';
import 'bucket_models.dart';
import 'bucket_repository.dart';

/// 서버 연결 전까지 쓰는 메모리 속 가짜 BucketRepository. 화면 테스트(screens_smoke_test)와 개발 중 화면 확인에 쓴다.
/// 모든 메서드는 fakeLatency로 짧게 기다려 실제 네트워크처럼 불러오는 중 화면이 보이게 한다. 앱을 끄면 바뀐 내용은 사라진다.
/// API 구현이 생기면 bucket의 *_providers.dart에서 이 클래스 대신 그것을 돌려주고, 이 파일은 테스트용으로 남긴다.
class FakeBucketRepository implements BucketRepository {
  static const _mom = FakeFamilyRepository.momId;
  static const _dad = FakeFamilyRepository.dadId;
  static const _me = FakeFamilyRepository.meId;
  static const _sister = FakeFamilyRepository.sisterId;

  final List<BucketItem> _items = [
    BucketItem(
      id: 'b-jeju',
      title: '가족 다 같이 제주도 한 달 살기',
      proposerId: _mom,
      proposedAt: DateTime(2026, 9, 2),
      withIds: const [],
      when: BucketWhen.someday,
      whenNote: '2027년 여름',
      meTooIds: const [_mom, _dad, _me, _sister],
    ),
    BucketItem(
      id: 'b-jirisan',
      title: '아빠랑 지리산 종주',
      proposerId: _me,
      proposedAt: DateTime(2026, 10, 12),
      withIds: const [_dad, _me],
      when: BucketWhen.nextSpring,
      meTooIds: const [_dad, _me],
      comments: const [
        BucketComment(id: 'c1', authorId: _dad, text: '무릎 괜찮을 때 가자. 봄이 딱 좋다'),
        BucketComment(id: 'c2', authorId: _mom, text: '나는 대피소에서 기다릴게'),
      ],
    ),
    BucketItem(
      id: 'b-kimchi',
      title: '엄마 김치 레시피 같이 담그기',
      proposerId: _sister,
      proposedAt: DateTime(2026, 10, 1),
      withIds: const [_mom, _sister],
      when: BucketWhen.thisYear,
      whenNote: '이번 김장 때',
      meTooIds: const [_mom, _sister, _me],
    ),
    BucketItem(
      id: 'b-photo',
      title: '할머니 댁에서 가족사진 찍기',
      proposerId: _dad,
      proposedAt: DateTime(2026, 8, 20),
      withIds: const [],
      when: BucketWhen.holiday,
      whenNote: '설날',
      meTooIds: const [_mom, _dad, _me, _sister],
    ),
    BucketItem(
      id: 'b-30th',
      title: '부모님 결혼 30주년 여행',
      proposerId: _me,
      proposedAt: DateTime(2025, 1, 5),
      withIds: const [_mom, _dad],
      when: BucketWhen.thisYear,
      doneAt: DateTime(2025, 5, 10),
      donePhotoSeeds: const [1, 4],
    ),
    BucketItem(
      id: 'b-baseball',
      title: '다 같이 야구장 가기',
      proposerId: _sister,
      proposedAt: DateTime(2025, 4, 1),
      withIds: const [],
      when: BucketWhen.thisYear,
      doneAt: DateTime(2025, 8, 15),
      donePhotoSeeds: const [4, 2],
    ),
    BucketItem(
      id: 'b-graduation',
      title: '동생 졸업식 다 같이',
      proposerId: _mom,
      proposedAt: DateTime(2025, 12, 1),
      withIds: const [],
      when: BucketWhen.thisYear,
      doneAt: DateTime(2026, 2, 20),
      donePhotoSeeds: const [2, 3],
    ),
  ];
  int _seq = 0;

  BucketItem _find(String id) {
    final found = _items.where((item) => item.id == id).firstOrNull;
    if (found == null) {
      throw const GoneFailure();
    }
    return found;
  }

  void _replace(BucketItem next) {
    _items[_items.indexWhere((item) => item.id == next.id)] = next;
  }

  @override
  Future<List<BucketItem>> items() => fakeLatency(() => [..._items]);

  @override
  Future<BucketItem> item(String id) => fakeLatency(() => _find(id));

  @override
  Future<BucketItem> add(BucketDraft draft) => fakeLatency(() {
    final created = BucketItem(
      id: 'b-new-${_seq++}',
      title: draft.title,
      proposerId: _me,
      proposedAt: DateTime.now(),
      withIds: draft.withIds,
      when: draft.when,
      meTooIds: const [_me],
    );
    _items.insert(0, created);
    return created;
  });

  @override
  Future<BucketItem> update(String id, BucketDraft draft) => fakeLatency(() {
    final next = _find(id)
        .copyWith(title: draft.title, withIds: draft.withIds, when: draft.when);
    _replace(next);
    return next;
  });

  @override
  Future<void> delete(String id) =>
      fakeLatency(() => _items.removeWhere((item) => item.id == id));

  @override
  Future<BucketItem> addComment(String id, String text) => fakeLatency(() {
    final item = _find(id);
    final next = item.copyWith(
      comments: [
        ...item.comments,
        BucketComment(id: 'c-new-${_seq++}', authorId: _me, text: text),
      ],
    );
    _replace(next);
    return next;
  });

  @override
  Future<BucketItem> deleteComment(String id, String commentId) =>
      fakeLatency(() {
        final item = _find(id);
        final next = item.copyWith(
          comments: item.comments.where((c) => c.id != commentId).toList(),
        );
        _replace(next);
        return next;
      });

  @override
  Future<BucketItem> toggleMeToo(String id) => fakeLatency(() {
    final item = _find(id);
    final ids = item.meTooIds.contains(_me)
        ? item.meTooIds.where((m) => m != _me).toList()
        : [...item.meTooIds, _me];
    final next = item.copyWith(meTooIds: ids);
    _replace(next);
    return next;
  });

  @override
  Future<BucketItem> complete(
    String id, {
    required DateTime date,
    String? note,
    List<String> photoPaths = const [],
  }) => fakeLatency(() {
    final next = _find(id)
        .copyWith(doneAt: date, doneNote: note, donePhotoSeeds: const [2, 4]);
    _replace(next);
    return next;
  });
}
