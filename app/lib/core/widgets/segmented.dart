import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text.dart';

/// 회색 상자 안에서 하나를 고르는 탭 (폴더/날짜/연도, 양력/음력, 유지 시간).
///
/// 흰 칸(thumb)은 하나만 그리고, 고른 칸 쪽으로 미끄러지게 옮긴다.
/// 예전에는 칸마다 흰 배경을 따로 켜고 껐는데, 그러면 누를 때 이전 칸이 사라지는 애니메이션이
/// 함께 보여 "다른 칸도 눌린 것처럼" 보였다. 칸 자체에는 눌림 효과(물결)를 두지 않는다.
///
/// 쓰는 곳: 앨범 탭, 날짜 고르기 시트(양력/음력), 상태 유지 시간.
class Segmented<T> extends StatelessWidget {
  const Segmented({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    required this.labelOf,
  });

  final List<T> options;
  final T selected;
  final ValueChanged<T> onChanged;
  final String Function(T) labelOf;

  static const _gap = 4.0;

  @override
  Widget build(BuildContext context) {
    final index = options.indexOf(selected);

    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.grey100,
        borderRadius: BorderRadius.circular(AppSizes.radiusInput),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final count = options.length;
          final width = (box.maxWidth - _gap * (count - 1)) / count;
          return Stack(
            children: [
              if (index >= 0)
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  left: index * (width + _gap),
                  top: 0,
                  bottom: 0,
                  width: width,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: const [
                        BoxShadow(color: AppColors.grey200, spreadRadius: 1),
                      ],
                    ),
                  ),
                ),
              Row(
                spacing: _gap,
                children: [
                  for (final option in options)
                    Expanded(
                      child: _Segment(
                        label: labelOf(option),
                        selected: option == selected,
                        onTap: () => onChanged(option),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

/// 칸 하나. 글자와 누를 영역만 맡고, 흰 배경은 [Segmented]가 따로 그린다.
class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: Text(
            label,
            style: AppText.label.copyWith(
              color: selected ? AppColors.grey900 : AppColors.grey600,
            ),
          ),
        ),
      ),
    );
  }
}
