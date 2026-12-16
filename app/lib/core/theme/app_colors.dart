import 'package:flutter/painting.dart';

/// 디자인 캔버스 "폰트, 색, 컴포넌트" 보드의 색 토큰.
///
/// 원칙: 내용(캐릭터, 그림 아이콘, 사진 자리)은 파스텔, 동작(버튼, 선택)은 진한 보라.
abstract final class AppColors {
  // 동작 색
  static const primary = Color(0xFF5B4BEB);
  static const primaryPressed = Color(0xFF4636D6);
  static const primaryWeak = Color(0xFFEFEDFF);
  static const primarySoft = Color(0xFFF3F1FF);
  static const primaryTint = Color(0xFFF7F6FF);
  static const primaryLine = Color(0xFFC9C0FF);

  // 하트, 새 소식 점
  static const heart = Color(0xFFFF6B4A);
  static const heartWeak = Color(0xFFFFF0EC);

  // 위험과 에러
  static const danger = Color(0xFFE5533A);
  static const dangerInk = Color(0xFFB4361C);
  static const dangerWeak = Color(0xFFFFF0EC);

  // 성공
  static const success = Color(0xFF18A57D);
  static const successWeak = Color(0xFFE6F7F1);

  // 회색 여섯 단계와 바탕
  static const grey900 = Color(0xFF191F28);
  static const grey800 = Color(0xFF333D4B);
  static const grey700 = Color(0xFF4E5968);
  static const grey600 = Color(0xFF6B7684);
  static const grey500 = Color(0xFF8B95A1);
  static const grey400 = Color(0xFFB0B8C1);
  static const grey200 = Color(0xFFE5E8EB);
  static const grey100 = Color(0xFFF2F4F6);
  static const grey50 = Color(0xFFF9FAFB);
  static const white = Color(0xFFFFFFFF);

  // 상태 칩 (내 상태 바꾸기)
  static const moodWeak = Color(0xFFFFF0EC);
  static const moodInk = Color(0xFFC2410C);
  static const contactWeak = Color(0xFFEAF3FF);
  static const contactInk = Color(0xFF1D5FBF);

  // 소셜 로그인
  static const kakao = Color(0xFFFEE500);

  /// 가족 공통 일정 색. 구성원 색은 [MascotColor]에 있다.
  static const familyEvent = Color(0xFF8B7CF6);

  /// 사진 자리에 쓰는 파스텔. 실제 사진이 붙기 전까지 목 데이터에서 쓴다.
  static const photoPlaceholders = [
    Color(0xFFE8E4FF),
    Color(0xFFFFE6DE),
    Color(0xFFDDF3EA),
    Color(0xFFFFF3CC),
    Color(0xFFDDEBFF),
    Color(0xFFECEEF1),
    Color(0xFFF6E3F0),
    Color(0xFFE3F0F6),
  ];
}
