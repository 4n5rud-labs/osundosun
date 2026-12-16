import '../../../core/api/api_client.dart';
import '../../../core/api/json_read.dart';
import '../../../core/api/session.dart';
import '../../../core/util/date_format.dart';
import 'family_models.dart';
import 'family_repository.dart';

/// [FamilyRepository]의 서버 구현. 경로는 서버 FamilyController, InviteController, UserController, AppController와 같다.
///
/// 가족 ID는 [SessionController]가 들고 있다. 가족을 만들거나 들어가거나 나가면 여기서 세션의 가족을 바꾸고,
/// 그러면 가족 단위 리포지토리 provider가 새로 만들어져 화면이 새 가족 내용을 불러온다.
class ApiFamilyRepository implements FamilyRepository {
  ApiFamilyRepository(this._api, this._session, this._familyId);

  final ApiClient _api;
  final SessionController _session;

  /// 이 리포지토리가 만들어질 때의 가족. 가족이 바뀌면 provider가 새 리포지토리를 만든다.
  final String _familyId;

  String get _familyPath => '/api/v1/families/${requireFamily(_familyId)}';

  @override
  Future<Family> currentFamily() async =>
      _family(await _api.getJson(_familyPath));

  @override
  Future<List<FamilySummary>> myFamilies() async {
    final body = await _api.getJson('/api/v1/families');
    return JsonRead.list(body['families'])
        .map(
          (family) => FamilySummary(
            id: family['id'] as String,
            name: family['name'] as String,
            // 서버 요약에는 인원만 있다. 가족마다 호칭을 다 불러오면 시트 하나에 요청이 가족 수만큼 나가서다.
            memberText: '${family['memberCount']}명',
          ),
        )
        .toList();
  }

  @override
  Future<void> switchFamily(String familyId) => _session.selectFamily(familyId);

  @override
  Future<Family> renameFamily(String name) async =>
      _family(await _api.patch(_familyPath, body: {'name': name}) as Json);

  @override
  Future<Family> updateNicknames(Map<String, String> nicknameByMemberId) async {
    final items = nicknameByMemberId.entries
        .map((entry) => {'targetUserId': entry.key, 'nickname': entry.value})
        .toList();
    final body = await _api.put(
      '$_familyPath/nicknames',
      body: {'nicknames': items},
    );
    return _family(body as Json);
  }

  @override
  Future<MyProfile> myProfile() async =>
      _profile(await _api.getJson('/api/v1/me'));

  @override
  Future<MyProfile> updateMyProfile(MyProfile profile) async {
    final body = await _api.patch(
      '/api/v1/me',
      body: {'name': profile.realName, 'color': JsonWrite.color(profile.color)},
    );
    return _profile(body as Json);
  }

  @override
  Future<void> removeMember(String memberId) =>
      _api.delete('$_familyPath/members/$memberId');

  /// 나간 뒤 남은 가족으로 세션을 옮긴다. 남은 가족이 없으면 라우터가 가족 만들기로 보낸다.
  @override
  Future<void> leaveFamily() async {
    await _api.post('$_familyPath/leave');
    await _session.reloadFamily();
  }

  @override
  Future<InviteLink> issueInviteLink() async =>
      _invite(await _api.post('$_familyPath/invites') as Json);

  /// 서버는 링크가 없으면 token, url, expiresAt을 null로 준다.
  @override
  Future<CurrentInvite> currentInvite() async {
    final body = await _api.getJson('$_familyPath/invites/current');
    return CurrentInvite(
      link: body['token'] == null ? null : _invite(body),
      joinedMemberIds: JsonRead.strings(body['joinedUserIds']),
    );
  }

  /// 기기 보고는 구성원 정보가 없어 가족 정보와 합친다. 기기를 한 번도 보고하지 않은 구성원(로그인만 한 사람)은 빠진다.
  @override
  Future<List<DeviceHealth>> deviceHealth() async {
    final family = await currentFamily();
    final body = await _api.getJson('$_familyPath/devices');
    final now = DateTime.now();
    return JsonRead.list(body['devices'])
        .where(
          (device) =>
              family.members.any((member) => member.id == device['userId']),
        )
        .map(
          (device) => DeviceHealth(
            member: family.memberById(device['userId'] as String),
            lastSeen: _lastSeen(
              JsonRead.instantOrNull(device['lastSeenAt']),
              now,
            ),
            notificationsOn: device['notificationsAllowed'] as bool,
            stepsAllowed: device['stepsAllowed'] as bool,
            appVersion: device['appVersion'] as String? ?? '',
            updateNeeded: device['updateNeeded'] as bool,
          ),
        )
        .toList();
  }

  @override
  Future<String> findFamilyByToken(String token) async {
    final body = await _api.getJson('/api/v1/invites/$token');
    return body['familyName'] as String;
  }

  /// 서버는 가족 만들기를 세 단계로 받는다: 약관 동의(POST /me/consents), 내 이름(PATCH /me), 가족(POST /families).
  /// 화면은 이 셋을 한 화면에서 받으므로 여기서 차례로 부른다. 이름이 없으면 서버가 PROFILE_REQUIRED(409)로 막는다.
  @override
  Future<Family> createFamily({
    required String name,
    required String myName,
  }) async {
    await _prepareMe(myName);
    final family = _family(
      await _api.post('/api/v1/families', body: {'name': name}) as Json,
    );
    await _session.selectFamily(family.id);
    return family;
  }

  @override
  Future<Family> joinFamily({
    required String token,
    required String myName,
  }) async {
    await _prepareMe(myName);
    final family = _family(
      await _api.post('/api/v1/invites/$token/accept') as Json,
    );
    await _session.selectFamily(family.id);
    return family;
  }

  /// 약관 동의가 필요하면 지금 버전에 동의하고, 이름을 저장한다.
  /// 화면(TermsAgreement)이 이용약관, 개인정보, 만 14세 이상을 모두 체크해야 버튼이 켜지므로 여기 오면 동의한 것이다.
  /// 버전을 서버에서 다시 읽는 이유: 앱에 버전을 박아 두면 약관이 바뀐 뒤 옛 앱이 VERSION_OUTDATED(409)로 가입을 못 한다.
  Future<void> _prepareMe(String myName) async {
    final me = await _api.getJson('/api/v1/me');
    if (me['consentRequired'] == true) {
      final terms = await _api.getJson('/api/v1/legal/terms');
      final privacy = await _api.getJson('/api/v1/legal/privacy');
      await _api.post(
        '/api/v1/me/consents',
        body: {
          'termsVersion': terms['version'],
          'privacyVersion': privacy['version'],
          'ageConfirmed': true,
        },
      );
    }
    if (me['name'] != myName) {
      await _api.patch('/api/v1/me', body: {'name': myName});
    }
  }

  static Family _family(Json body) {
    return Family(
      id: body['id'] as String,
      name: body['name'] as String,
      members: JsonRead.list(body['members']).map(_member).toList(),
    );
  }

  /// 호칭을 아직 안 정했으면 서버는 nickname을 null로 준다. 그때는 본명으로 부른다.
  static Member _member(Json body) {
    final realName = body['realName'] as String? ?? '';
    return Member(
      id: body['userId'] as String,
      realName: realName,
      nickname: body['nickname'] as String? ?? realName,
      color: JsonRead.color(body['color']),
      isMe: body['me'] as bool,
      isOwner: body['role'] == 'OWNER',
      joinedAt: JsonRead.instantOrNull(body['joinedAt']),
    );
  }

  static MyProfile _profile(Json body) => MyProfile(
    realName: body['name'] as String? ?? '',
    color: JsonRead.color(body['color']),
  );

  static InviteLink _invite(Json body) => InviteLink(
    token: body['token'] as String,
    url: body['url'] as String,
    expiresAt: JsonRead.instant(body['expiresAt']),
  );

  /// "오늘 오전 8:30", "어제", "10월 24일". 보고가 없으면 "기록 없음".
  static String _lastSeen(DateTime? seenAt, DateTime now) {
    if (seenAt == null) {
      return '기록 없음';
    }
    final day = KDate.relativeDay(seenAt, now);
    return day == '오늘' ? '오늘 ${KDate.time(seenAt)}' : day;
  }
}
