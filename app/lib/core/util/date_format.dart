/// 화면에 쓰는 날짜와 시간 글자. intl 로케일 초기화 없이 쓰려고 직접 만들었다.
abstract final class KDate {
  static const weekdays = ['월', '화', '수', '목', '금', '토', '일'];

  /// "일요일"
  static String weekday(DateTime d) => '${weekdays[d.weekday - 1]}요일';

  /// "10월 26일"
  static String monthDay(DateTime d) => '${d.month}월 ${d.day}일';

  /// "10월 26일 일요일"
  static String monthDayWeekday(DateTime d) => '${monthDay(d)} ${weekday(d)}';

  /// "2026년 10월 26일"
  static String full(DateTime d) => '${d.year}년 ${monthDay(d)}';

  /// "오후 6:30"
  static String time(DateTime d) {
    final period = d.hour < 12 ? '오전' : '오후';
    final hour12 = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final minute = d.minute.toString().padLeft(2, '0');
    return '$period $hour12:$minute';
  }

  /// "오후 6:30 – 8:30". 같은 오전, 오후면 뒤쪽은 줄인다.
  static String timeRange(DateTime start, DateTime? end) {
    if (end == null) {
      return time(start);
    }
    final samePeriod = (start.hour < 12) == (end.hour < 12);
    final endText = samePeriod ? time(end).substring(3) : time(end);
    return '${time(start)}부터 $endText까지';
  }

  static bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// 오늘이면 "오늘", 어제면 "어제", 아니면 "10월 24일".
  static String relativeDay(DateTime d, DateTime now) {
    final diff = dateOnly(now).difference(dateOnly(d)).inDays;
    if (diff == 0) {
      return '오늘';
    }
    if (diff == 1) {
      return '어제';
    }
    return monthDay(d);
  }

  /// "D-3", 당일은 "D-day".
  static String dDay(DateTime target, DateTime now) {
    final diff = dateOnly(target).difference(dateOnly(now)).inDays;
    if (diff == 0) {
      return 'D-day';
    }
    return diff > 0 ? 'D-$diff' : 'D+${-diff}';
  }

  /// 댓글 시각. "방금", "12분 전", "3시간 전", 그 뒤로는 [relativeDay].
  static String ago(DateTime time, DateTime now) {
    final diff = now.difference(time);
    if (diff.inMinutes < 1) {
      return '방금';
    }
    if (diff.inHours < 1) {
      return '${diff.inMinutes}분 전';
    }
    if (diff.inHours < 24 && sameDay(time, now)) {
      return '${diff.inHours}시간 전';
    }
    return relativeDay(time, now);
  }
}
