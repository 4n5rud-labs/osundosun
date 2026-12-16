import '../../../core/model/mascot_color.dart';

/// 가족 구성원. [nickname]은 "내가" 이 사람을 부르는 이름이라 보는 사람마다 다르다.
class Member {
  const Member({
    required this.id,
    required this.realName,
    required this.nickname,
    required this.color,
    this.isMe = false,
    this.isOwner = false,
    this.joinedAt,
  });

  final String id;
  final String realName;
  final String nickname;
  final MascotColor color;
  final bool isMe;
  final bool isOwner;
  final DateTime? joinedAt;

  /// 화면에 보이는 이름. 나는 언제나 "나".
  String get displayName => isMe ? '나' : nickname;

  Member copyWith({String? realName, String? nickname, MascotColor? color}) {
    return Member(
      id: id,
      realName: realName ?? this.realName,
      nickname: nickname ?? this.nickname,
      color: color ?? this.color,
      isMe: isMe,
      isOwner: isOwner,
      joinedAt: joinedAt,
    );
  }
}

/// 가족과 구성원. [me]는 나, [memberById]로 id에서 구성원을 찾는다.
class Family {
  const Family({required this.id, required this.name, required this.members});

  final String id;
  final String name;
  final List<Member> members;

  Member get me => members.firstWhere((member) => member.isMe);

  List<Member> get others => members.where((member) => !member.isMe).toList();

  /// id로 구성원을 찾는다. 없으면 [departed]를 돌려준다.
  ///
  /// 없을 수 있는 이유: 가족을 나간 사람이 남긴 댓글, 사진, 투표가 그대로 남아 있다.
  /// 예전에는 firstWhere가 StateError를 던져 그 글이 있는 화면 전체가 빨간 오류로 깨졌다.
  Member memberById(String id) {
    for (final member in members) {
      if (member.id == id) {
        return member;
      }
    }
    return departed(id);
  }

  /// 가족을 나간 사람 자리에 보이는 회색 구성원. 화면에서는 "나간 가족"으로 보인다.
  static Member departed(String id) => Member(
    id: id,
    realName: '나간 가족',
    nickname: '나간 가족',
    color: MascotColor.lavender,
  );

  /// "엄마, 아빠, 나, 동생"처럼 이름을 이어 붙인다. 넘치면 "외 N명".
  String memberSummary({int max = 4}) {
    final names = members.map((member) => member.displayName).toList();
    if (names.length <= max) {
      return names.join(', ');
    }
    return '${names.take(3).join(', ')} 외 ${names.length - 3}명';
  }

  Family copyWith({String? name, List<Member>? members}) {
    return Family(
      id: id,
      name: name ?? this.name,
      members: members ?? this.members,
    );
  }
}

/// 가족 바꾸기 시트에 보이는 요약.
class FamilySummary {
  const FamilySummary({
    required this.id,
    required this.name,
    required this.memberText,
  });

  final String id;
  final String name;
  final String memberText;
}

/// 가족 초대 링크. 서버 InviteResponse(token, url, expiresAt)와 같다.
/// [url]은 공유 시트로 그대로 보내는 주소이고, [token]은 링크 끝부분이다.
/// 24시간 동안 여러 사람이 쓸 수 있고, 새 링크를 받으면 이전 링크는 무효가 된다.
class InviteLink {
  const InviteLink({
    required this.token,
    required this.url,
    required this.expiresAt,
  });

  final String token;
  final String url;
  final DateTime expiresAt;

  /// 링크 끝의 토큰 모양. 서버 FamilyInviteService.TOKEN_PATTERN과 같다(base64url 22자).
  static final tokenPattern = RegExp(r'^[A-Za-z0-9_-]{22}$');

  /// 붙여넣은 글에서 토큰을 찾는다. 카톡 메시지를 통째로 붙여넣어도 되게
  /// 글 안의 ".../i/토큰" 부분을 찾고, 토큰만 붙여넣은 경우도 받는다. 못 찾으면 null.
  static String? tokenFrom(String text) {
    final trimmed = text.trim();
    if (tokenPattern.hasMatch(trimmed)) {
      return trimmed;
    }
    final match = RegExp(r'/i/([A-Za-z0-9_-]{22})(?![A-Za-z0-9_-])')
        .firstMatch(trimmed);
    return match?.group(1);
  }
}

/// 지금 쓸 수 있는 초대 링크와, 그 링크로 들어온 구성원. 링크가 없거나 지났으면 [link]가 null이다.
class CurrentInvite {
  const CurrentInvite({required this.link, required this.joinedMemberIds});

  final InviteLink? link;
  final List<String> joinedMemberIds;
}

/// 가족 설정의 "가족 폰 상태".
class DeviceHealth {
  const DeviceHealth({
    required this.member,
    required this.lastSeen,
    required this.notificationsOn,
    required this.stepsAllowed,
    required this.appVersion,
    this.updateNeeded = false,
  });

  final Member member;
  final String lastSeen;
  final bool notificationsOn;
  final bool stepsAllowed;
  final String appVersion;

  /// 최신 버전보다 낮은 앱을 쓰고 있다.
  final bool updateNeeded;
}

/// 내 프로필: 본명과 먼지 캐릭터 색. 생일은 기념일에서 정한다.
class MyProfile {
  const MyProfile({required this.realName, required this.color});

  final String realName;
  final MascotColor color;
}
