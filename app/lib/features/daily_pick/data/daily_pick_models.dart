/// 오늘의 한 명. 운영자가 넣은 질문 중 하나가 매일 자정에 바뀐다.
class DailyPick {
  const DailyPick({
    required this.dateKey,
    required this.dateLabel,
    required this.question,
    required this.pickedCount,
    required this.totalCount,
    this.myPickId,
    this.winnerId,
    this.winnerVotes = 0,
    this.reasonCount = 0,
  });

  /// yyyy-MM-dd. 결과 화면 경로에 쓴다.
  final String dateKey;
  final String dateLabel;
  final String question;
  final int pickedCount;
  final int totalCount;
  final String? myPickId;
  final String? winnerId;
  final int winnerVotes;
  final int reasonCount;

  /// 내가 고르면 결과가 열린다.
  bool get resultOpen => myPickId != null;
}

/// 결과의 한 줄: 뽑힌 사람과 그 사람을 고른 가족.
class PickVote {
  const PickVote({required this.memberId, required this.voterIds});

  final String memberId;
  final List<String> voterIds;
}

/// 고른 이유 한마디.
class PickReason {
  const PickReason({required this.voterId, required this.text});

  final String voterId;
  final String text;
}

/// 그날 결과. [winnerMonthCount]는 뽑힌 사람이 이번 달 몇 번째인지("이번 달 3번째").
class PickResult {
  const PickResult({
    required this.dateKey,
    required this.question,
    required this.votes,
    required this.reasons,
    required this.totalCount,
    required this.winnerMonthCount,
  });

  final String dateKey;
  final String question;

  /// 표가 많은 순서.
  final List<PickVote> votes;
  final List<PickReason> reasons;
  final int totalCount;

  /// 이번 달에 뽑힌 횟수 (오늘 포함).
  final int winnerMonthCount;

  PickVote get winner => votes.first;
}

/// 지난 결과 목록의 하루.
class PickHistoryEntry {
  const PickHistoryEntry({
    required this.dateKey,
    required this.dateLabel,
    required this.question,
    required this.winnerId,
    required this.votes,
  });

  final String dateKey;
  final String dateLabel;
  final String question;
  final String winnerId;
  final int votes;
}

/// 지난 결과 화면 전체(이번 달 사람별 횟수와 날마다의 결과).
class PickHistory {
  const PickHistory({
    required this.monthLabel,
    required this.days,
    required this.countsByMember,
    required this.entries,
  });

  final String monthLabel;
  final int days;
  final Map<String, int> countsByMember;
  final List<PickHistoryEntry> entries;
}
