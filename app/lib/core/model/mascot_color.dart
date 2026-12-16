import 'package:flutter/painting.dart';

/// 먼지 캐릭터 색. 서버와 DB에는 [name]을 대문자로 바꾼 키(CORAL 등)만 오간다.
enum MascotColor {
  coral(
    label: '코랄',
    body: Color(0xFFFF9B80),
    strong: Color(0xFFFF7A59),
    weak: Color(0xFFFFE6DE),
  ),
  sky(
    label: '하늘',
    body: Color(0xFF8CC2FF),
    strong: Color(0xFF4C9BFF),
    weak: Color(0xFFDDEBFF),
  ),
  mint(
    label: '민트',
    body: Color(0xFF7ED9BE),
    strong: Color(0xFF2FBF94),
    weak: Color(0xFFDDF3EA),
  ),
  yellow(
    label: '노랑',
    body: Color(0xFFFFD45C),
    strong: Color(0xFFF5B400),
    weak: Color(0xFFFFF3CC),
  ),
  lavender(
    label: '라벤더',
    body: Color(0xFFC9C0FF),
    strong: Color(0xFF8B7CF6),
    weak: Color(0xFFE8E4FF),
  );

  const MascotColor({
    required this.label,
    required this.body,
    required this.strong,
    required this.weak,
  });

  final String label;

  /// 캐릭터 몸 채움 색.
  final Color body;

  /// 캘린더 점, 걸음 막대처럼 작은 표시에 쓰는 진한 색.
  final Color strong;

  /// 사진 자리나 옅은 바탕.
  final Color weak;

  String get apiKey => name.toUpperCase();

  static MascotColor fromApiKey(String key) {
    return MascotColor.values.firstWhere(
      (color) => color.apiKey == key,
      orElse: () => MascotColor.lavender,
    );
  }
}
