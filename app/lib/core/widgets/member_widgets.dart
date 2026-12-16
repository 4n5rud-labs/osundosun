import 'package:flutter/material.dart';

import '../model/mascot_color.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text.dart';
import 'mascot.dart';

/// 캐릭터 아래 이름 (홈 "지금 우리 가족" 줄, 오늘의 한 명 카드).
class MascotWithName extends StatelessWidget {
  const MascotWithName({
    super.key,
    required this.color,
    required this.name,
    this.caption,
    this.size = AppSizes.mascotMd,
    this.onTap,
  });

  final MascotColor color;
  final String name;
  final String? caption;
  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      label: caption == null ? name : '$name, $caption',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSizes.radiusTile),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              Mascot(color: color, size: size),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppText.captionStrong.copyWith(color: AppColors.grey900),
              ),
              if (caption != null)
                Text(
                  caption!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppText.small,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 사람을 고르는 동그란 캐릭터 버튼 ("누구랑", "누구의 날").
class MemberToggle extends StatelessWidget {
  const MemberToggle({
    super.key,
    required this.color,
    required this.name,
    required this.selected,
    required this.onTap,
  });

  final MascotColor color;
  final String name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      label: name,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            AnimatedOpacity(
              duration: const Duration(milliseconds: 120),
              opacity: selected ? 1 : 0.4,
              child: Mascot(color: color, size: AppSizes.mascotMd),
            ),
            // 이름이 길어도 옆 칸을 밀지 않게 폭을 정하고 한 줄로 자른다(가족이 많을 때 Wrap으로 줄을 바꾼다).
            SizedBox(
              width: AppSizes.mascotMd + 24,
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppText.captionStrong.copyWith(
                  color: selected ? AppColors.grey900 : AppColors.grey500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 구성원을 가로 한 줄로 늘어놓는 줄. 가족 수에 따라 배치를 바꾼다.
///
/// [maxEven]명까지는 칸을 똑같이 나눈다(2명이면 두 칸이 넓게, 4명이면 네 칸).
/// 그보다 많으면 칸 폭을 [itemWidth]로 고정하고 옆으로 밀어 보게 한다.
/// 예전처럼 늘 Expanded로 나누면 20명 넘는 가족에서 칸이 15픽셀쯤으로 좁아져 이름이 다 잘렸다.
///
/// 쓰는 곳: 홈의 지금 우리 가족 줄과 오늘의 한 명 줄, 지난 결과의 뽑힌 횟수, 일정 상세의 함께하는 사람.
class MemberStrip extends StatelessWidget {
  const MemberStrip({
    super.key,
    required this.children,
    this.maxEven = 5,
    this.itemWidth = 64,
  });

  final List<Widget> children;
  final int maxEven;
  final double itemWidth;

  @override
  Widget build(BuildContext context) {
    if (children.length <= maxEven) {
      return Row(
        children: [for (final child in children) Expanded(child: child)],
      );
    }
    // 옆으로 밀 때는 마지막 칸이 반쯤 잘려 보이게 칸 폭을 맞춘다.
    // 칸이 딱 맞게 떨어지면 더 있다는 걸 알 수 없어서(가족 22명 캡처에서 4명만 보였음).
    return LayoutBuilder(
      builder: (context, box) {
        // 폭이 정해지지 않았거나(가로 스크롤 안) 한 칸도 안 들어가면 기본 폭을 쓴다.
        var width = itemWidth;
        final fit = box.maxWidth.isFinite
            ? (box.maxWidth / itemWidth).floor()
            : 0;
        if (fit >= 1) {
          width = box.maxWidth / (fit + 0.5);
          if (width < itemWidth * 0.85 && fit >= 2) {
            width = box.maxWidth / (fit - 0.5);
          }
        }
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final child in children)
                SizedBox(width: width, child: child),
            ],
          ),
        );
      },
    );
  }
}
