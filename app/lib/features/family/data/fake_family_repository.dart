import '../../../core/data/app_failure.dart';
import '../../../core/data/fake_latency.dart';
import '../../../core/model/mascot_color.dart';
import 'family_models.dart';
import 'family_repository.dart';

/// 서버 연결 전까지 쓰는 메모리 속 가짜 FamilyRepository. 화면 테스트(screens_smoke_test)와 개발 중 화면 확인에 쓴다.
/// 모든 메서드는 fakeLatency로 짧게 기다려 실제 네트워크처럼 불러오는 중 화면이 보이게 한다. 앱을 끄면 바뀐 내용은 사라진다.
/// API 구현이 생기면 family의 *_providers.dart에서 이 클래스 대신 그것을 돌려주고, 이 파일은 테스트용으로 남긴다.
class FakeFamilyRepository implements FamilyRepository {
  FakeFamilyRepository() {
    final size = debugFamilySize;
    if (size != null) {
      _family = _family.copyWith(members: _membersFor(size));
    }
  }

  /// 화면 테스트에서 가족 수 끝값(2명, 20명 넘게)을 확인할 때만 바꾼다. null이면 기본 4명.
  /// 2명이면 엄마와 나만 남고, 다른 가짜 데이터가 가리키는 아빠와 동생은 "나간 가족"으로 보인다.
  /// 4명보다 많으면 이름이 긴 구성원을 뒤에 덧붙인다.
  static int? debugFamilySize;

  List<Member> _membersFor(int size) {
    final base = _family.members;
    if (size <= 2) {
      return base.where((m) => m.id == momId || m.id == meId).toList();
    }
    if (size <= base.length) {
      return base.take(size).toList();
    }
    const colors = MascotColor.values;
    return [
      ...base,
      for (var i = base.length; i < size; i++)
        Member(
          id: 'm-extra-$i',
          realName: '김가족구성원$i',
          nickname: i.isEven ? '큰집 막내 사촌동생 $i' : '이모$i',
          color: colors[i % colors.length],
          joinedAt: DateTime(2026, 10, 4),
        ),
    ];
  }

  static const momId = 'm-mom';
  static const dadId = 'm-dad';
  static const meId = 'm-me';
  static const sisterId = 'm-sister';

  Family _family = Family(
    id: 'f-home',
    name: '우리 가족',
    members: [
      Member(
        id: momId,
        realName: '박순자',
        nickname: '엄마',
        color: MascotColor.coral,
        isOwner: true,
        joinedAt: DateTime(2026, 10, 1),
      ),
      Member(
        id: dadId,
        realName: '김철수',
        nickname: '아빠',
        color: MascotColor.sky,
        joinedAt: DateTime(2026, 10, 2),
      ),
      Member(
        id: meId,
        realName: '김민준',
        nickname: '나',
        color: MascotColor.mint,
        isMe: true,
        joinedAt: DateTime(2026, 10, 1),
      ),
      Member(
        id: sisterId,
        realName: '김민지',
        nickname: '동생',
        color: MascotColor.yellow,
        joinedAt: DateTime(2026, 10, 3),
      ),
    ],
  );

  @override
  Future<Family> currentFamily() => fakeLatency(() => _family);

  @override
  Future<List<FamilySummary>> myFamilies() => fakeLatency(
    () => [
      FamilySummary(
        id: _family.id,
        name: _family.name,
        memberText: _family.memberSummary(),
      ),
      const FamilySummary(
        id: 'f-inlaws',
        name: '처가 식구',
        memberText: '장모님, 장인어른, 아내 외 2명',
      ),
    ],
  );

  @override
  Future<void> switchFamily(String familyId) => fakeLatency(() {});

  @override
  Future<Family> renameFamily(String name) => fakeLatency(() {
    _family = _family.copyWith(name: name);
    return _family;
  });

  @override
  Future<Family> updateNicknames(Map<String, String> nicknameByMemberId) =>
      fakeLatency(() {
        final members = _family.members
            .map(
              (member) => nicknameByMemberId.containsKey(member.id)
                  ? member.copyWith(nickname: nicknameByMemberId[member.id])
                  : member,
            )
            .toList();
        _family = _family.copyWith(members: members);
        return _family;
      });

  MyProfile _profile = const MyProfile(
    realName: '김민준',
    color: MascotColor.mint,
  );

  @override
  Future<MyProfile> myProfile() => fakeLatency(() => _profile);

  @override
  Future<MyProfile> updateMyProfile(MyProfile profile) => fakeLatency(() {
    _profile = profile;
    final members = _family.members
        .map(
          (member) => member.isMe
              ? member.copyWith(
                  realName: profile.realName,
                  color: profile.color,
                )
              : member,
        )
        .toList();
    _family = _family.copyWith(members: members);
    return _profile;
  });

  @override
  Future<void> removeMember(String memberId) => fakeLatency(() {
    final members = _family.members
        .where((member) => member.id != memberId)
        .toList();
    _family = _family.copyWith(members: members);
  });

  @override
  Future<void> leaveFamily() => fakeLatency(() {});

  InviteLink? _invite;

  @override
  Future<InviteLink> issueInviteLink() => fakeLatency(
    () => _invite = InviteLink(
      token: 'k3Vq9xTz0bLm2RfWc7YhNa',
      url: 'https://osondoson.togetherbros.uk/i/k3Vq9xTz0bLm2RfWc7YhNa',
      expiresAt: DateTime.now().add(const Duration(hours: 24)),
    ),
  );

  @override
  Future<CurrentInvite> currentInvite() => fakeLatency(() {
    final invite = _invite;
    if (invite == null || invite.expiresAt.isBefore(DateTime.now())) {
      return const CurrentInvite(link: null, joinedMemberIds: []);
    }
    return CurrentInvite(link: invite, joinedMemberIds: const [dadId]);
  });

  @override
  Future<List<DeviceHealth>> deviceHealth() => fakeLatency(
    () => [
      DeviceHealth(
        member: _family.memberById(momId),
        lastSeen: '오늘 오전 8:30',
        notificationsOn: true,
        stepsAllowed: true,
        appVersion: '1.0.0',
        updateNeeded: true,
      ),
      DeviceHealth(
        member: _family.memberById(dadId),
        lastSeen: '어제',
        notificationsOn: false,
        stepsAllowed: true,
        appVersion: '1.1.0',
      ),
    ],
  );

  @override
  Future<String> findFamilyByToken(String token) => fakeLatency(() {
    // 목 데이터 규칙: expired로 시작하면 만료된 링크, invalid로 시작하면 무효인 링크다.
    if (token.startsWith('expired')) {
      throw const InviteExpiredFailure();
    }
    if (token.startsWith('invalid')) {
      throw const InviteInvalidFailure();
    }
    return _family.name;
  });

  @override
  Future<Family> createFamily({required String name, required String myName}) =>
      fakeLatency(() {
        _family = _family.copyWith(name: name);
        return _family;
      });

  @override
  Future<Family> joinFamily({required String token, required String myName}) =>
      fakeLatency(() => _family);
}
