/// 오늘 가족 걸음 합계와 사람별 걸음, 여정 위치.
class StepsToday {
  const StepsToday({
    required this.goal,
    required this.byMember,
    required this.journey,
  });

  final int goal;
  final Map<String, int> byMember;

  /// "서울에서 대전까지"처럼 누적 걸음으로 걷는 길.
  final Journey journey;

  int get total => byMember.values.fold(0, (sum, steps) => sum + steps);

  int get remaining => (goal - total).clamp(0, goal);

  double get ratio => goal == 0 ? 0 : (total / goal).clamp(0, 1);
}

/// 가족 걸음을 합쳐 도는 여정(서울에서 출발해 전국 한 바퀴)의 지금 구간.
class Journey {
  const Journey({required this.from, required this.to, required this.ratio});

  final String from;
  final String to;
  final double ratio;
}

/// 이번 주 하루의 가족 걸음.
class WeekDay {
  const WeekDay({
    required this.label,
    required this.total,
    required this.reached,
  });

  final String label;
  final int total;
  final bool reached;
}

/// 걸음 목표 설정.
class StepSettings {
  const StepSettings({
    required this.goal,
    required this.shareMine,
    required this.notifyGoal,
    required this.eveningSummary,
  });

  final int goal;
  final bool shareMine;
  final bool notifyGoal;
  final bool eveningSummary;

  StepSettings copyWith({
    int? goal,
    bool? shareMine,
    bool? notifyGoal,
    bool? eveningSummary,
  }) {
    return StepSettings(
      goal: goal ?? this.goal,
      shareMine: shareMine ?? this.shareMine,
      notifyGoal: notifyGoal ?? this.notifyGoal,
      eveningSummary: eveningSummary ?? this.eveningSummary,
    );
  }
}
