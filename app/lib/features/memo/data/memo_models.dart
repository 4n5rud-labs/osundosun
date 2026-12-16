/// 가족 메모 보드. 현관 비밀번호, 보험 번호, 병원 연락처처럼 가족이 같이 찾는 것.
enum MemoCategory {
  home('집'),
  health('건강'),
  money('돈과 보험'),
  contact('연락처');

  const MemoCategory(this.label);

  final String label;
}

/// 본문에서 "라벨: 값" 모양인 줄. 메모 보기에서 따로 복사할 수 있다.
class MemoField {
  const MemoField({required this.label, required this.value});

  final String label;
  final String value;

  static final _phone = RegExp(r'^0\d{1,2}-?\d{3,4}-?\d{4}$');

  bool get isPhone => _phone.hasMatch(value.replaceAll(' ', ''));
}

/// 가족 메모. [locked]는 열 때 화면 잠금을 한 번 더 묻는 표시이고 암호화와는 따로다(본문은 서버가 늘 암호화한다). [audienceIds]가 비면 가족 모두.
class Memo {
  const Memo({
    required this.id,
    required this.category,
    required this.title,
    required this.content,
    required this.locked,
    required this.audienceIds,
    required this.updatedById,
    required this.updatedAt,
  });

  final String id;
  final MemoCategory category;
  final String title;
  final String content;
  final bool locked;

  /// 비어 있으면 가족 모두.
  final List<String> audienceIds;
  final String updatedById;
  final DateTime updatedAt;

  /// "라벨: 값" 줄만 뽑는다.
  List<MemoField> get fields => content
      .split('\n')
      .map((line) => line.split(':'))
      .where((parts) => parts.length >= 2 && parts.first.trim().isNotEmpty)
      .map(
        (parts) => MemoField(
          label: parts.first.trim(),
          value: parts.skip(1).join(':').trim(),
        ),
      )
      .where((field) => field.value.isNotEmpty)
      .toList();

  /// "라벨: 값"이 아닌 나머지 글.
  String get note => content
      .split('\n')
      .where((line) => !line.contains(':'))
      .join('\n')
      .trim();

  MemoField? get phone => fields.where((field) => field.isPhone).firstOrNull;

  /// 목록에서 복사 버튼이 복사할 값. 값이 하나뿐인 메모만.
  MemoField? get singleCopy => fields.length == 1 ? fields.first : null;
}

/// 메모 쓰기와 고치기 화면의 입력값.
class MemoDraft {
  const MemoDraft({
    required this.category,
    required this.title,
    required this.content,
    required this.locked,
    required this.audienceIds,
  });

  final MemoCategory category;
  final String title;
  final String content;
  final bool locked;
  final List<String> audienceIds;
}
