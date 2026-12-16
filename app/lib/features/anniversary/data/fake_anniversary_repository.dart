import '../../../core/data/app_failure.dart';
import '../../../core/data/fake_latency.dart';
import '../../../core/util/date_format.dart';
import '../../family/data/fake_family_repository.dart';
import 'anniversary_models.dart';
import 'anniversary_repository.dart';

/// 서버 연결 전까지 쓰는 메모리 속 가짜 AnniversaryRepository. 화면 테스트(screens_smoke_test)와 개발 중 화면 확인에 쓴다.
/// 모든 메서드는 fakeLatency로 짧게 기다려 실제 네트워크처럼 불러오는 중 화면이 보이게 한다. 앱을 끄면 바뀐 내용은 사라진다.
/// API 구현이 생기면 anniversary의 *_providers.dart에서 이 클래스 대신 그것을 돌려주고, 이 파일은 테스트용으로 남긴다.
class FakeAnniversaryRepository implements AnniversaryRepository {
  FakeAnniversaryRepository() {
    final today = KDate.dateOnly(DateTime.now());
    DateTime inDays(int days) => today.add(Duration(days: days));

    _items.addAll([
      Anniversary(
        id: 'a-dad-birthday',
        title: '아빠 생신',
        kind: AnniversaryKind.birthday,
        memberIds: const [FakeFamilyRepository.dadId],
        month: inDays(3).month,
        day: inDays(3).day,
        nextDate: inDays(3),
        wishOwnerId: FakeFamilyRepository.dadId,
      ),
      Anniversary(
        id: 'a-wedding',
        title: '부모님 결혼기념일',
        kind: AnniversaryKind.wedding,
        memberIds: const [
          FakeFamilyRepository.momId,
          FakeFamilyRepository.dadId,
        ],
        month: inDays(41).month,
        day: inDays(41).day,
        nextDate: inDays(41),
        startYear: inDays(41).year - 35,
      ),
      Anniversary(
        id: 'a-mom-birthday',
        title: '엄마 생신',
        kind: AnniversaryKind.birthday,
        memberIds: const [FakeFamilyRepository.momId],
        month: 2,
        day: 3,
        lunar: true,
        nextDate: inDays(124),
        wishOwnerId: FakeFamilyRepository.momId,
      ),
      Anniversary(
        id: 'a-sister-birthday',
        title: '동생 생일',
        kind: AnniversaryKind.birthday,
        memberIds: const [FakeFamilyRepository.sisterId],
        month: inDays(203).month,
        day: inDays(203).day,
        nextDate: inDays(203),
        wishOwnerId: FakeFamilyRepository.sisterId,
      ),
      Anniversary(
        id: 'a-grandpa',
        title: '할아버지 기일',
        kind: AnniversaryKind.memorial,
        memberIds: const [],
        month: 8,
        day: 14,
        lunar: true,
        nextDate: inDays(310),
      ),
    ]);

    _wishes.addAll([
      Wish(
        id: 'w1',
        ownerId: FakeFamilyRepository.dadId,
        title: '등산 스틱 (카본)',
        price: 89000,
        note: '가볍고 접히는 걸로. 지난번 지리산 갈 때 무릎이 좀 아팠어요.',
        link: 'https://example.com/stick',
        createdAt: inDays(-14),
        colorSeed: 1,
      ),
      Wish(
        id: 'w2',
        ownerId: FakeFamilyRepository.dadId,
        title: '블루투스 이어폰',
        price: 129000,
        note: '운동할 때 쓰게',
        createdAt: inDays(-10),
        colorSeed: 4,
      ),
      Wish(
        id: 'w3',
        ownerId: FakeFamilyRepository.dadId,
        title: '손목 혈압계',
        price: 65000,
        createdAt: inDays(-8),
        colorSeed: 2,
      ),
      Wish(
        id: 'w4',
        ownerId: FakeFamilyRepository.dadId,
        title: '목 베개',
        price: 32000,
        createdAt: inDays(-3),
        colorSeed: 3,
      ),
      Wish(
        id: 'w5',
        ownerId: FakeFamilyRepository.momId,
        title: '꽃무늬 앞치마',
        price: 24000,
        createdAt: inDays(-20),
        colorSeed: 6,
      ),
      Wish(
        id: 'w6',
        ownerId: FakeFamilyRepository.momId,
        title: '전기 주전자',
        price: 45000,
        note: '물 빨리 끓는 걸로',
        createdAt: inDays(-12),
        colorSeed: 0,
      ),
      Wish(
        id: 'w7',
        ownerId: FakeFamilyRepository.meId,
        title: '캠핑 의자',
        price: 59000,
        createdAt: inDays(-30),
        colorSeed: 2,
      ),
      Wish(
        id: 'w8',
        ownerId: FakeFamilyRepository.sisterId,
        title: '무선 키보드',
        price: 79000,
        note: '흰색이요',
        createdAt: inDays(-5),
        colorSeed: 5,
      ),
    ]);
  }

  final List<Anniversary> _items = [];
  final List<Wish> _wishes = [];
  int _seq = 0;
  AnniversarySettings _settings = const AnniversarySettings(
    remindWeekBefore: true,
    autoLunar: true,
  );

  @override
  Future<List<Anniversary>> upcoming() => fakeLatency(
    () => [..._items]..sort((a, b) => a.nextDate.compareTo(b.nextDate)),
  );

  @override
  Future<Anniversary> add(AnniversaryDraft draft) => fakeLatency(() {
    final created = _fromDraft('a-new-${_seq++}', draft);
    _items.add(created);
    return created;
  });

  @override
  Future<Anniversary> anniversary(String id) => fakeLatency(() => _find(id));

  @override
  Future<Anniversary> update(String id, AnniversaryDraft draft) =>
      fakeLatency(() {
        final index = _items.indexOf(_find(id));
        final updated = _fromDraft(id, draft);
        _items[index] = updated;
        return updated;
      });

  @override
  Future<void> delete(String id) =>
      fakeLatency(() => _items.removeWhere((item) => item.id == id));

  Anniversary _find(String id) {
    final found = _items.where((item) => item.id == id).firstOrNull;
    if (found == null) {
      throw const GoneFailure();
    }
    return found;
  }

  /// 음력은 서버가 양력으로 바꿔 준다. 가짜 저장소는 그냥 양력으로 친다.
  static Anniversary _fromDraft(String id, AnniversaryDraft draft) {
    final now = DateTime.now();
    var next = DateTime(now.year, draft.month, draft.day);
    if (next.isBefore(KDate.dateOnly(now))) {
      next = DateTime(now.year + 1, draft.month, draft.day);
    }
    final birthdayOf =
        draft.kind == AnniversaryKind.birthday && draft.memberIds.length == 1
        ? draft.memberIds.first
        : null;
    return Anniversary(
      id: id,
      title: draft.title,
      kind: draft.kind,
      memberIds: draft.memberIds,
      month: draft.month,
      day: draft.day,
      lunar: draft.lunar,
      startYear: draft.startYear,
      nextDate: next,
      wishOwnerId: birthdayOf,
    );
  }

  @override
  Future<AnniversarySettings> settings() => fakeLatency(() => _settings);

  @override
  Future<AnniversarySettings> saveSettings(AnniversarySettings value) =>
      fakeLatency(() => _settings = value);

  @override
  Future<Map<String, int>> wishCounts() => fakeLatency(() {
    final counts = <String, int>{};
    for (final wish in _wishes) {
      counts.update(wish.ownerId, (count) => count + 1, ifAbsent: () => 1);
    }
    return counts;
  });

  @override
  Future<List<Wish>> wishesOf(String memberId) => fakeLatency(
    () => _wishes.where((wish) => wish.ownerId == memberId).toList(),
  );

  @override
  Future<Wish> wish(String id) => fakeLatency(() {
    final found = _wishes.where((wish) => wish.id == id).firstOrNull;
    if (found == null) {
      throw const GoneFailure();
    }
    return found;
  });

  @override
  Future<Wish> addWish(WishDraft draft) => fakeLatency(() {
    final created = Wish(
      id: 'w-new-${_seq++}',
      ownerId: FakeFamilyRepository.meId,
      title: draft.title,
      price: draft.price,
      link: draft.link,
      note: draft.note,
      photoPath: draft.photoPath,
      createdAt: DateTime.now(),
      colorSeed: _seq,
    );
    _wishes.add(created);
    return created;
  });

  @override
  Future<Wish> updateWish(String id, WishDraft draft) => fakeLatency(() {
    final index = _wishes.indexWhere((wish) => wish.id == id);
    if (index < 0) {
      throw const GoneFailure();
    }
    final old = _wishes[index];
    final updated = Wish(
      id: id,
      ownerId: old.ownerId,
      title: draft.title,
      price: draft.price,
      link: draft.link,
      note: draft.note,
      photoPath: draft.photoPath,
      createdAt: old.createdAt,
      colorSeed: old.colorSeed,
    );
    _wishes[index] = updated;
    return updated;
  });

  @override
  Future<void> deleteWish(String id) =>
      fakeLatency(() => _wishes.removeWhere((wish) => wish.id == id));
}
