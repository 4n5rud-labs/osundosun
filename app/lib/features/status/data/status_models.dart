import 'package:flutter/material.dart';

/// 상태 고르기 화면의 묶음(지금 하는 일, 기분, 연락).
enum StatusGroup {
  activity('지금 하는 일'),
  mood('기분'),
  contact('연락');

  const StatusGroup(this.label);

  final String label;
}

/// 고를 수 있는 상태 하나. 여러 개를 같이 고를 수 있다.
enum StatusOption {
  working(StatusGroup.activity, '일하는 중', Icons.work_outline_rounded),
  moving(StatusGroup.activity, '이동 중', Icons.directions_bus_outlined),
  exercising(StatusGroup.activity, '운동 중', Icons.directions_run_rounded),
  eating(StatusGroup.activity, '밥 먹는 중', Icons.restaurant_rounded),
  studying(StatusGroup.activity, '공부 중', Icons.menu_book_rounded),
  resting(StatusGroup.activity, '쉬는 중', Icons.weekend_outlined),
  sleeping(StatusGroup.activity, '자는 중', Icons.bedtime_outlined),
  hospital(StatusGroup.activity, '병원 가는 중', Icons.local_hospital_outlined),
  traveling(StatusGroup.activity, '여행 중', Icons.luggage_outlined),
  fine(StatusGroup.mood, '잘 지내요', Icons.sentiment_satisfied_rounded),
  happy(StatusGroup.mood, '기분 좋아요', Icons.sentiment_very_satisfied_rounded),
  soso(StatusGroup.mood, '그저 그래요', Icons.sentiment_neutral_rounded),
  tired(StatusGroup.mood, '피곤해요', Icons.battery_2_bar_rounded),
  sick(StatusGroup.mood, '아파요', Icons.sick_outlined),
  callOk(StatusGroup.contact, '통화 괜찮아요', Icons.call_outlined),
  busy(StatusGroup.contact, '지금은 바빠요', Icons.do_not_disturb_on_outlined),
  slowReply(StatusGroup.contact, '답장 늦어요', Icons.schedule_rounded);

  const StatusOption(this.group, this.label, this.icon);

  final StatusGroup group;
  final String label;
  final IconData icon;

  static List<StatusOption> of(StatusGroup group) =>
      values.where((option) => option.group == group).toList();
}

/// 상태가 얼마 동안 보일지(1시간, 오늘 하루, 바꿀 때까지). 지나면 상태가 없어진 것으로 보인다.
enum StatusDuration {
  oneHour('1시간'),
  today('오늘 하루'),
  untilChanged('바꿀 때까지');

  const StatusDuration(this.label);

  final String label;
}

/// 한 사람의 지금 상태.
class MemberStatus {
  const MemberStatus({
    required this.memberId,
    required this.options,
    required this.updatedLabel,
    this.note,
    this.quickReplies = const [],
    this.duration = StatusDuration.today,
  });

  final String memberId;
  final List<StatusOption> options;
  final String updatedLabel;
  final String? note;

  /// 상태에 맞춰 보여 주는 빠른 답장 ("괜찮아요?").
  final List<String> quickReplies;
  final StatusDuration duration;

  /// 첫 번째로 고른 상태. 홈의 한 줄 요약에 쓴다.
  String get headline => options.isEmpty ? '상태 없음' : options.first.label;

  /// "일하는 중, 피곤해요, 통화 괜찮아요"
  String get summary => options.map((option) => option.label).join(', ');
}
