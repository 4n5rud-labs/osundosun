import 'anniversary_models.dart';

/// 기념일과 위시리스트의 경계. 위시는 화면이 기념일 탭 안에 있어서 같은 인터페이스에 두었다.
/// 서버는 기념일이 /families/{id}/anniversaries, 위시가 /families/{id}/wishes로 나뉘어 있다.
abstract interface class AnniversaryRepository {
  /// 가까운 날부터.
  Future<List<Anniversary>> upcoming();

  /// POST .../anniversaries.
  Future<Anniversary> add(AnniversaryDraft draft);

  /// GET .../anniversaries/{id}. 없으면 [GoneFailure].
  Future<Anniversary> anniversary(String id);

  /// PUT .../anniversaries/{id}.
  Future<Anniversary> update(String id, AnniversaryDraft draft);

  /// DELETE .../anniversaries/{id}.
  Future<void> delete(String id);

  /// 기념일 알림 설정. GET .../anniversaries/settings.
  Future<AnniversarySettings> settings();

  /// PUT .../anniversaries/settings.
  Future<AnniversarySettings> saveSettings(AnniversarySettings value);

  /// 구성원 id별 위시 수. GET .../wishes/counts.
  Future<Map<String, int>> wishCounts();

  /// 한 사람의 위시. GET .../wishes?ownerId=.
  Future<List<Wish>> wishesOf(String memberId);

  /// GET .../wishes/{id}.
  Future<Wish> wish(String id);

  /// 내 위시리스트에 올린다.
  Future<Wish> addWish(WishDraft draft);

  /// 올린 사람만 고친다.
  Future<Wish> updateWish(String id, WishDraft draft);

  /// 올린 사람만 지운다. DELETE .../wishes/{id}.
  Future<void> deleteWish(String id);
}
