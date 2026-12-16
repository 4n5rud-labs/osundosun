import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text.dart';

/// 고르는 칩. 높이 36 (작은 칩 32), 고르면 검정 바탕.
class SelectChip extends StatelessWidget {
  const SelectChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.small = false,
    this.dotColor,
    this.leading,
    this.selectedBackground = AppColors.grey900,
    this.selectedForeground = AppColors.white,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final bool small;
  final Color? dotColor;
  final Widget? leading;
  final Color selectedBackground;
  final Color selectedForeground;

  @override
  Widget build(BuildContext context) {
    final height = small ? AppSizes.chipHeightSmall : AppSizes.chipHeight;
    final background = selected ? selectedBackground : AppColors.grey100;
    final foreground = selected ? selectedForeground : AppColors.grey700;

    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: background,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            height: height,
            padding: EdgeInsets.symmetric(horizontal: small ? 12 : 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                if (dotColor != null)
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: dotColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ?leading,
                Text(
                  label,
                  style: AppText.label.copyWith(
                    color: foreground,
                    fontSize: small ? 13 : 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 여러 칩을 줄바꿈하며 늘어놓는다.
class ChipWrap extends StatelessWidget {
  const ChipWrap({super.key, required this.children, this.spacing = 8});

  final List<Widget> children;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return Wrap(spacing: spacing, runSpacing: spacing, children: children);
  }
}

/// 해야 할 일에만 쓰는 알약 표시 ("아직 안 했어요"). 상태 표시는 글자로만 한다.
class TodoPill extends StatelessWidget {
  const TodoPill(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      alignment: Alignment.center,
      decoration: const ShapeDecoration(
        color: AppColors.heartWeak,
        shape: StadiumBorder(),
      ),
      child: Text(
        label,
        style: AppText.small.copyWith(
          color: AppColors.dangerInk,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
