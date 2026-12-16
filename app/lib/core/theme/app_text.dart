import 'package:flutter/painting.dart';

import 'app_colors.dart';

/// 글자 스타일. 크기는 "기본" 글씨 기준이고, 글씨 크기 설정은 MediaQuery의
/// textScaler로 한 번에 키운다 (main.dart의 [TextSizeScope] 참고).
abstract final class AppText {
  static const _family = 'Pretendard';

  static const display = TextStyle(
    fontFamily: _family,
    fontSize: 26,
    height: 1.35,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
    color: AppColors.grey900,
  );
  static const title = TextStyle(
    fontFamily: _family,
    fontSize: 22,
    height: 1.4,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    color: AppColors.grey900,
  );
  static const heading = TextStyle(
    fontFamily: _family,
    fontSize: 20,
    height: 1.4,
    fontWeight: FontWeight.w700,
    color: AppColors.grey900,
  );
  static const cardTitle = TextStyle(
    fontFamily: _family,
    fontSize: 18,
    height: 1.4,
    fontWeight: FontWeight.w700,
    color: AppColors.grey900,
  );
  static const headerTitle = TextStyle(
    fontFamily: _family,
    fontSize: 17,
    height: 1.4,
    fontWeight: FontWeight.w600,
    color: AppColors.grey900,
  );
  static const section = headerTitle;
  static const button = TextStyle(
    fontFamily: _family,
    fontSize: 17,
    fontWeight: FontWeight.w600,
    color: AppColors.white,
  );
  static const bodyStrong = TextStyle(
    fontFamily: _family,
    fontSize: 16,
    height: 1.5,
    fontWeight: FontWeight.w600,
    color: AppColors.grey900,
  );
  static const body = TextStyle(
    fontFamily: _family,
    fontSize: 16,
    height: 1.6,
    fontWeight: FontWeight.w400,
    color: AppColors.grey800,
  );
  static const rowTitle = TextStyle(
    fontFamily: _family,
    fontSize: 15,
    height: 1.45,
    fontWeight: FontWeight.w600,
    color: AppColors.grey900,
  );
  static const row = TextStyle(
    fontFamily: _family,
    fontSize: 15,
    height: 1.5,
    fontWeight: FontWeight.w400,
    color: AppColors.grey900,
  );
  static const label = TextStyle(
    fontFamily: _family,
    fontSize: 14,
    height: 1.4,
    fontWeight: FontWeight.w600,
    color: AppColors.grey700,
  );
  static const caption = TextStyle(
    fontFamily: _family,
    fontSize: 13,
    height: 1.45,
    fontWeight: FontWeight.w400,
    color: AppColors.grey600,
  );
  static const captionStrong = TextStyle(
    fontFamily: _family,
    fontSize: 13,
    height: 1.45,
    fontWeight: FontWeight.w600,
    color: AppColors.grey600,
  );
  static const small = TextStyle(
    fontFamily: _family,
    fontSize: 12,
    height: 1.4,
    fontWeight: FontWeight.w400,
    color: AppColors.grey600,
  );
  static const tab = TextStyle(
    fontFamily: _family,
    fontSize: 11,
    fontWeight: FontWeight.w600,
  );
}
