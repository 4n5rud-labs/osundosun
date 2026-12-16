import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'buttons.dart';
import 'flat_icon.dart';

/// 아직 데이터가 없는 화면의 공통 모양. 가족 투표 목록의 빈 화면을 기준으로 맞췄다.
///
/// 모양: 평면 아이콘 하나, 한 줄 문구, 할 일이 있으면 글자 폭만큼의 작은 버튼 하나.
/// 회색 안내문을 여러 줄 붙이지 않는다("AI slop"으로 꼽은 패턴).
///
/// [compact]가 false면 화면 한가운데 놓는다(목록 전체가 빈 화면).
/// true면 위아래 여백만 두고 그 자리에 놓는다(캘린더의 날짜 아래처럼 화면 일부만 빈 경우).
///
/// 쓰는 곳: 투표, 알림, 메모, 버킷리스트, 기념일, 앨범(폴더, 날짜, 연도, 폴더 안), 오늘의 한 장 모아 보기,
/// 사진 댓글, 지난 결과, 캘린더 날짜 아래.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.compact = false,
  });

  final FlatIconAsset icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final label = actionLabel;
    final column = Column(
      mainAxisSize: MainAxisSize.min,
      spacing: compact ? 12 : 16,
      children: [
        FlatIcon(icon, size: compact ? 64 : 88),
        Text(
          message,
          textAlign: TextAlign.center,
          style: AppText.body.copyWith(color: AppColors.grey700),
        ),
        if (label != null && onAction != null)
          PillButton(
            label: label,
            small: true,
            expand: false,
            onPressed: onAction,
          ),
      ],
    );

    if (compact) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Center(child: column),
      );
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: column,
      ),
    );
  }
}
