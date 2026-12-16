import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text.dart';

enum ButtonTone { primary, neutral, danger, kakao, dark }

/// 알약 모양 큰 버튼. 기본 높이 56, 보조 48.
///
/// [loading]이 true이면 점 세 개로 바뀌고 다시 누를 수 없다.
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.tone = ButtonTone.primary,
    this.small = false,
    this.loading = false,
    this.leading,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final ButtonTone tone;
  final bool small;
  final bool loading;
  final Widget? leading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final height = small ? AppSizes.buttonHeightSmall : AppSizes.buttonHeight;
    final (background, foreground) = _colors();
    final disabled = onPressed == null;

    final Widget content;
    if (loading) {
      content = _LoadingDots(color: foreground);
    } else {
      content = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 8)],
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: AppText.button.copyWith(
                color: foreground,
                fontSize: small ? 15 : 17,
              ),
            ),
          ),
        ],
      );
    }

    return SizedBox(
      width: expand ? double.infinity : null,
      height: height,
      child: Material(
        color: disabled && !loading ? AppColors.grey100 : background,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: loading ? null : onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            // expand가 false면 Center가 남은 폭을 다 차지하지 않게 widthFactor 1로 글자 폭에 맞춘다.
            // 이게 없으면 Column 안 빈 화면에서 "작은 버튼"도 화면 끝까지 늘어났다.
            child: Center(
              widthFactor: expand ? null : 1,
              child: disabled && !loading
                  ? DefaultTextStyle.merge(
                      style: const TextStyle(color: AppColors.grey500),
                      child: Text(
                        label,
                        style: AppText.button.copyWith(
                          color: AppColors.grey500,
                          fontSize: small ? 15 : 17,
                        ),
                      ),
                    )
                  : content,
            ),
          ),
        ),
      ),
    );
  }

  (Color, Color) _colors() {
    return switch (tone) {
      ButtonTone.primary => (AppColors.primary, AppColors.white),
      ButtonTone.neutral => (AppColors.grey100, AppColors.grey700),
      ButtonTone.danger => (AppColors.danger, AppColors.white),
      ButtonTone.kakao => (AppColors.kakao, AppColors.grey900),
      ButtonTone.dark => (AppColors.grey900, AppColors.white),
    };
  }
}

class _LoadingDots extends StatelessWidget {
  const _LoadingDots({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '처리하는 중',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
        ],
      ),
    );
  }
}

/// 화면 아래에 붙는 버튼 영역. 키보드와 홈 인디케이터를 피한다.
class BottomActionBar extends StatelessWidget {
  const BottomActionBar({
    super.key,
    required this.children,
    this.horizontalPadding = AppSizes.formPadding,
  });

  final List<Widget> children;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          8,
          horizontalPadding,
          0,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: children,
        ),
      ),
    );
  }
}

/// 글자만 있는 버튼 ("전체 보기", "편집" 같은 것).
class TextLink extends StatelessWidget {
  const TextLink({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = AppColors.grey600,
    this.bold = false,
    this.leading,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final bool bold;
  final IconData? leading;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.minTap),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              if (leading != null) Icon(leading, size: 16, color: color),
              Text(
                label,
                style: AppText.label.copyWith(
                  color: color,
                  fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 둥근 아이콘 버튼 (메모 복사, 전화, 하트 같은 동작).
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.size = 36,
    this.background = AppColors.grey100,
    this.foreground = AppColors.grey700,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final double size;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: SizedBox(
        width: AppSizes.minTap,
        height: AppSizes.minTap,
        child: Center(
          child: Material(
            color: background,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              child: SizedBox(
                width: size,
                height: size,
                child: Icon(icon, size: size * 0.5, color: foreground),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
