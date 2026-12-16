import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/preferences/text_size.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';

/// 5-16. 글씨 크기. 고르면 바로 앱 전체에 적용된다.
class TextSizeScreen extends ConsumerWidget {
  const TextSizeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(textSizeProvider);

    return Scaffold(
      appBar: const AppHeader(title: '글씨 크기'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          for (final option in TextSizeOption.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _OptionCard(
                option: option,
                selected: option == current,
                onTap: () => ref.read(textSizeProvider.notifier).select(option),
              ),
            ),
        ],
      ),
    );
  }
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final TextSizeOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // 미리 보기는 앱 배율을 빼고 그 옵션 배율만 적용해서 세 개를 나란히 비교한다.
    return Semantics(
      selected: selected,
      button: true,
      label: option.label,
      excludeSemantics: true,
      child: Material(
        color: selected ? AppColors.primaryTint : AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusCard),
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.grey200,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSizes.radiusCard),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              spacing: 14,
              children: [
                CheckDot(selected: selected),
                Expanded(
                  child: MediaQuery.withClampedTextScaling(
                    minScaleFactor: option.scale,
                    maxScaleFactor: option.scale,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 4,
                      children: [
                        Text(option.label, style: AppText.bodyStrong),
                        Text(
                          '엄마가 오늘의 한 명으로 나를 골랐어요.',
                          style: AppText.body.copyWith(
                            color: AppColors.grey700,
                          ),
                        ),
                      ],
                    ),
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
