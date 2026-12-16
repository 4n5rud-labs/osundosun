import '../model/mascot_color.dart';
import 'api_client.dart';

/// 서버 JSON을 앱 모델로 옮길 때 반복되는 변환. API 리포지토리들이 같이 쓴다.
///
/// 서버 규칙:
/// - 시각(Instant)은 "2026-11-04T06:20:43Z" 같은 UTC 문자열이다. 화면은 폰 시간대로 보여 주므로 toLocal로 바꾼다.
/// - 날짜(LocalDate)는 "2026-11-04"다. 시간대가 없으니 그대로 그날 0시로 읽는다.
/// - enum은 대문자 이름(CORAL)이다. 앱 enum은 소문자(coral)라 이름을 바꿔 맞춘다.
abstract final class JsonRead {
  static DateTime instant(Object? value) =>
      DateTime.parse(value as String).toLocal();

  static DateTime? instantOrNull(Object? value) =>
      value == null ? null : instant(value);

  /// "2026-11-04" → 그날 0시(폰 시간대).
  static DateTime date(Object? value) {
    final parts = (value as String).split('-').map(int.parse).toList();
    return DateTime(parts[0], parts[1], parts[2]);
  }

  static DateTime? dateOrNull(Object? value) =>
      value == null ? null : date(value);

  static MascotColor color(Object? value) {
    final name = (value as String?)?.toLowerCase();
    return MascotColor.values.firstWhere(
      (color) => color.name == name,
      // 서버에 새 색이 생겼는데 앱이 옛 버전이면 첫 색으로 그린다. 앱이 죽는 것보다 낫다.
      orElse: () => MascotColor.values.first,
    );
  }

  /// 서버 enum 이름(THIS_YEAR)을 앱 enum(thisYear)으로. 밑줄을 빼고 대소문자를 무시해 맞춘다.
  /// 모르는 값이면 [fallback], 그것도 없으면 첫 값. 서버가 값을 늘렸을 때 옛 앱이 죽지 않게 하려고.
  static T enumOf<T extends Enum>(
    List<T> values,
    Object? value, {
    T? fallback,
  }) {
    final key = (value as String?)?.replaceAll('_', '').toLowerCase();
    return values.where((item) => item.name.toLowerCase() == key).firstOrNull ??
        fallback ??
        values.first;
  }

  static List<Json> list(Object? value) =>
      (value as List? ?? const []).cast<Json>();

  static List<String> strings(Object? value) =>
      (value as List? ?? const []).cast<String>();
}

/// 앱 값을 서버 JSON으로 보낼 때.
abstract final class JsonWrite {
  static String color(MascotColor color) => color.name.toUpperCase();

  /// 앱 enum(thisYear)을 서버 이름(THIS_YEAR)으로.
  static String enumName(Enum value) => value.name
      .replaceAllMapped(RegExp('[A-Z]'), (match) => '_${match[0]}')
      .toUpperCase();

  /// 그날을 "2026-11-04"로.
  static String date(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

  /// 폰 시각을 시간대가 붙은 문자열로("2026-11-04T09:00:00+09:00"). 서버 OffsetDateTime으로 받는 곳(일정)에 쓴다.
  /// UTC로 바꿔 보내지 않는 이유: 종일 일정은 서버가 날짜만 쓰는데, 한국 0시를 UTC로 바꾸면 전날 15시가 되어 하루가 밀린다.
  static String offsetDateTime(DateTime local) {
    final offset = local.timeZoneOffset;
    final sign = offset.isNegative ? '-' : '+';
    final minutes = offset.inMinutes.abs();
    String two(int value) => value.toString().padLeft(2, '0');
    final clock =
        '${two(local.hour)}:${two(local.minute)}:${two(local.second)}';
    return '${date(local)}T$clock$sign${two(minutes ~/ 60)}:${two(minutes % 60)}';
  }

  /// 폰 시각을 UTC Instant 문자열로.
  static String instant(DateTime time) => time.toUtc().toIso8601String();
}
