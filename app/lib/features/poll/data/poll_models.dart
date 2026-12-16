/// 투표 선택지와 고른 사람들.
class PollOption {
  const PollOption({
    required this.id,
    required this.label,
    required this.voterIds,
    this.addedById,
  });

  final String id;
  final String label;
  final List<String> voterIds;

  /// 투표를 만든 사람이 아닌 가족이 더한 선택지면 그 사람.
  final String? addedById;
}

class Poll {
  const Poll({
    required this.id,
    required this.question,
    required this.options,
    required this.multiple,
    required this.allowAdd,
    required this.createdById,
    required this.memberIds,
    this.deadline,
    this.closed = false,
    this.decidedOptionId,
  });

  final String id;
  final String question;
  final List<PollOption> options;
  final bool multiple;
  final bool allowAdd;
  final String createdById;

  /// 투표할 수 있는 가족. 아직 안 한 사람을 고르는 데 쓴다.
  final List<String> memberIds;
  final DateTime? deadline;
  final bool closed;

  /// 끝난 뒤 만든 사람이 정한 결과.
  final String? decidedOptionId;

  PollOption? get decidedOption =>
      options.where((option) => option.id == decidedOptionId).firstOrNull;

  Set<String> get voterIds =>
      options.expand((option) => option.voterIds).toSet();

  List<String> get notVotedIds =>
      memberIds.where((id) => !voterIds.contains(id)).toList();

  Set<String> votesOf(String memberId) => options
      .where((option) => option.voterIds.contains(memberId))
      .map((option) => option.id)
      .toSet();

  int get topCount => options.fold(
    0,
    (top, option) =>
        option.voterIds.length > top ? option.voterIds.length : top,
  );
}

/// 투표 만들기 화면의 입력값.
class PollDraft {
  const PollDraft({
    required this.question,
    required this.options,
    required this.multiple,
    required this.allowAdd,
    this.deadline,
  });

  final String question;
  final List<String> options;
  final bool multiple;
  final bool allowAdd;
  final DateTime? deadline;
}
