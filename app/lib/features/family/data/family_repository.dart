import 'family_models.dart';

/// 가족과 구성원. 서버 API(family 태그)가 생기면 이 인터페이스를 구현한
/// ApiFamilyRepository를 만들어 [familyRepositoryProvider]만 바꾸면 된다.
abstract interface class FamilyRepository {
  /// 지금 보고 있는 가족과 구성원(호칭 포함). GET /families/{id}.
  Future<Family> currentFamily();

  /// GET /families.
  Future<List<FamilySummary>> myFamilies();

  /// 보고 있는 가족을 바꾼다. 서버 호출 없이 앱에 저장만 한다.
  Future<void> switchFamily(String familyId);

  /// PATCH /families/{id}. 구성원 누구나.
  Future<Family> renameFamily(String name);

  /// 내가 다른 사람을 부르는 호칭. PUT /families/{id}/nicknames.
  Future<Family> updateNicknames(Map<String, String> nicknameByMemberId);

  /// GET /me.
  Future<MyProfile> myProfile();

  /// 이름과 캐릭터 색. PATCH /me.
  Future<MyProfile> updateMyProfile(MyProfile profile);

  /// 구성원 내보내기. DELETE /families/{id}/members/{userId}. 만든 사람만(아니면 403).
  Future<void> removeMember(String memberId);

  /// POST /families/{id}/leave. 만든 사람이 나가면 가장 먼저 들어온 사람에게 넘어간다.
  Future<void> leaveFamily();

  /// 새 초대 링크(24시간). POST /families/{id}/invites. 이전 링크는 무효가 된다.
  Future<InviteLink> issueInviteLink();

  /// 지금 링크와 그 링크로 들어온 사람. GET /families/{id}/invites/current. 링크를 새로 만들지 않는다.
  Future<CurrentInvite> currentInvite();

  /// 가족 폰 상태. GET /families/{id}/devices.
  Future<List<DeviceHealth>> deviceHealth();

  /// 초대 링크의 토큰으로 가족 이름을 찾는다. GET /invites/{token}.
  /// 없거나 무효면 [InviteInvalidFailure](404), 24시간이 지났으면 [InviteExpiredFailure](410).
  Future<String> findFamilyByToken(String token);

  /// POST /families.
  Future<Family> createFamily({required String name, required String myName});

  /// POST /invites/{token}/accept. 실패는 [findFamilyByToken]과 같다.
  Future<Family> joinFamily({required String token, required String myName});
}
