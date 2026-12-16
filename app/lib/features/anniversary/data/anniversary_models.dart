export '../../../core/util/number_format.dart' show formatWon;

/// 기념일 종류. 서버 AnniversaryKind와 이름이 같다.
enum AnniversaryKind {
  birthday('생일'),
  wedding('결혼기념일'),
  memorial('기일'),
  other('그 밖의 날');

  const AnniversaryKind(this.label);

  final String label;
}

/// 기념일. 음력이면 [month], [day]는 음력 날짜이고 [nextDate]는 서버가 올해 양력으로 바꿔 준 날.
class Anniversary {
  const Anniversary({
    required this.id,
    required this.title,
    required this.kind,
    required this.memberIds,
    required this.month,
    required this.day,
    required this.nextDate,
    this.lunar = false,
    this.startYear,
    this.wishOwnerId,
  });

  final String id;
  final String title;
  final AnniversaryKind kind;
  final List<String> memberIds;
  final int month;
  final int day;
  final DateTime nextDate;
  final bool lunar;
  final int? startYear;

  /// 생일이면 그 사람의 위시리스트로 이어진다.
  final String? wishOwnerId;

  int? yearsAt(DateTime date) =>
      startYear == null ? null : date.year - startYear!;
}

/// 기념일 추가와 고치기 화면의 입력값. [lunar]이면 [month], [day]는 음력 날짜이고 서버가 해마다 양력으로 바꾼다.
class AnniversaryDraft {
  const AnniversaryDraft({
    required this.title,
    required this.kind,
    required this.memberIds,
    required this.month,
    required this.day,
    required this.lunar,
    this.startYear,
  });

  final String title;
  final AnniversaryKind kind;
  final List<String> memberIds;
  final int month;
  final int day;
  final bool lunar;
  final int? startYear;
}

/// 기념일 알림 설정. [remindWeekBefore]면 일주일 전에도 알림, [autoLunar]면 생일을 음력으로 기본 선택.
class AnniversarySettings {
  const AnniversarySettings({
    required this.remindWeekBefore,
    required this.autoLunar,
  });

  final bool remindWeekBefore;
  final bool autoLunar;
}

/// 위시리스트 한 줄. 누가 준비하는지는 일부러 두지 않았다(기획: 보기까지만).
class Wish {
  const Wish({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.createdAt,
    this.price,
    this.link,
    this.note,
    this.photoPath,
    this.colorSeed = 0,
  });

  final String id;
  final String ownerId;
  final String title;
  final DateTime createdAt;
  final int? price;
  final String? link;
  final String? note;

  /// 사진 한 장. 서버 연결 전에는 기기 파일 경로, 연결 뒤에는 내려받기 주소.
  final String? photoPath;
  final int colorSeed;
}

/// 위시 올리기와 고치기 화면의 입력값. [photoPath]는 고른 사진 파일(올릴 때 media 업로드를 거친다).
class WishDraft {
  const WishDraft({
    required this.title,
    this.price,
    this.link,
    this.note,
    this.photoPath,
  });

  final String title;
  final int? price;
  final String? link;
  final String? note;
  final String? photoPath;
}
