import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';

/// 처음 들어올 때 화면들의 공통 틀: 진행 막대, 큰 제목, 내용, 아래 버튼.
class OnboardingFrame extends StatelessWidget {
  const OnboardingFrame({
    super.key,
    required this.title,
    required this.children,
    required this.actions,
    this.step,
    this.totalSteps = 3,
    this.leading = HeaderLeading.back,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;
  final List<Widget> actions;

  /// 1부터. null이면 진행 막대를 숨긴다.
  final int? step;
  final int totalSteps;
  final HeaderLeading leading;

  @override
  Widget build(BuildContext context) {
    final step = this.step;
    return Scaffold(
      appBar: AppHeader(title: '', leading: leading),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (step != null)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.formPadding,
              ),
              child: Semantics(
                label: '$totalSteps단계 중 $step단계',
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: step / totalSteps,
                    minHeight: 4,
                    color: AppColors.primary,
                    backgroundColor: AppColors.grey100,
                  ),
                ),
              ),
            ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.formPadding,
                24,
                AppSizes.formPadding,
                24,
              ),
              children: [
                Semantics(
                  header: true,
                  child: Text(title, style: AppText.display),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    subtitle!,
                    style: AppText.body.copyWith(color: AppColors.grey700),
                  ),
                ],
                const SizedBox(height: 32),
                ...children,
              ],
            ),
          ),
          BottomActionBar(children: actions),
        ],
      ),
    );
  }
}
