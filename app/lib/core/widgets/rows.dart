import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text.dart';

/// 구역 제목과 오른쪽 링크.
class SectionTitle extends StatelessWidget {
  const SectionTitle(
    this.title, {
    super.key,
    this.trailing,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSizes.pagePadding),
    this.small = false,
  });

  final String title;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: SizedBox(
        height: AppSizes.minTap,
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  style: small ? AppText.rowTitle : AppText.section,
                ),
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

/// 작은 회색 묶음 제목 ("지금 하는 일", "종류").
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.color = AppColors.grey600});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: AppText.captionStrong.copyWith(color: color));
  }
}

/// 구역을 나누는 8px 회색 띠.
class SectionBand extends StatelessWidget {
  const SectionBand({super.key, this.margin = const EdgeInsets.only(top: 16)});

  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: AppSizes.sectionDivider,
      margin: margin,
      color: AppColors.grey100,
    );
  }
}

/// 제목과 보조 글, 오른쪽 값과 화살표가 있는 목록 행.
class NavRow extends StatelessWidget {
  const NavRow({
    super.key,
    required this.title,
    this.subtitle,
    this.value,
    this.leading,
    this.trailing,
    this.onTap,
    this.showChevron = true,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSizes.pagePadding),
    this.titleStyle,
  });

  final String title;
  final String? subtitle;
  final String? value;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool showChevron;
  final EdgeInsetsGeometry padding;
  final TextStyle? titleStyle;

  @override
  Widget build(BuildContext context) {
    final minHeight = subtitle == null
        ? AppSizes.rowText
        : (leading == null ? AppSizes.rowTwoLine : AppSizes.rowAvatar);

    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: minHeight),
        child: Padding(
          padding: padding,
          child: Row(
            spacing: 14,
            children: [
              ?leading,
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(title, style: titleStyle ?? AppText.bodyStrong),
                      if (subtitle != null)
                        Text(subtitle!, style: AppText.caption),
                    ],
                  ),
                ),
              ),
              if (value != null)
                Text(
                  value!,
                  style: AppText.row.copyWith(color: AppColors.grey700),
                ),
              ?trailing,
              if (showChevron && onTap != null)
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.grey400,
                  size: 22,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 제목과 설명, 오른쪽 스위치가 있는 행.
class SwitchRow extends StatelessWidget {
  const SwitchRow({
    super.key,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSizes.pagePadding),
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: InkWell(
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: padding,
            child: Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        Text(title, style: AppText.bodyStrong),
                        if (subtitle != null)
                          Text(subtitle!, style: AppText.caption),
                      ],
                    ),
                  ),
                ),
                Switch(value: value, onChanged: onChanged),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 입력 화면의 "이름 / 값 >" 행 (날짜, 시간, 장소처럼 눌러서 고르는 칸).
class PickerRow extends StatelessWidget {
  const PickerRow({
    super.key,
    required this.label,
    required this.value,
    this.onTap,
    this.icon,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSizes.formPadding),
  });

  final String label;
  final String value;
  final VoidCallback? onTap;
  final IconData? icon;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.rowText),
        child: Padding(
          padding: padding,
          child: Row(
            spacing: 12,
            children: [
              if (icon != null) Icon(icon, size: 20, color: AppColors.grey500),
              Text(
                label,
                style: AppText.row.copyWith(color: AppColors.grey600),
              ),
              Expanded(
                child: Text(
                  value,
                  textAlign: TextAlign.right,
                  style: AppText.rowTitle,
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.grey400,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 연회색 바탕에 둥근 모서리 묶음 (요약 카드, 안내 상자).
class SoftPanel extends StatelessWidget {
  const SoftPanel({
    super.key,
    required this.child,
    this.color = AppColors.grey50,
    this.padding = const EdgeInsets.all(16),
    this.radius = AppSizes.radiusCard,
    this.margin = EdgeInsets.zero,
    this.onTap,
  });

  final Widget child;
  final Color color;
  final EdgeInsetsGeometry padding;
  final double radius;
  final EdgeInsetsGeometry margin;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin,
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}
