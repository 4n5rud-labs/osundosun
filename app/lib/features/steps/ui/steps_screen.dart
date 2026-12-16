import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/data/async_combine.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/util/number_format.dart';
import '../../../core/widgets/widgets.dart';
import '../../family/data/family_models.dart';
import '../../family/family_providers.dart';
import '../data/steps_models.dart';
import '../steps_providers.dart';

/// 5-2. 함께 걷기. 순위 없이 가족 합계로 하루 목표를 채운다.
class StepsScreen extends ConsumerWidget {
  const StepsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = combineAsync(
      ref.watch(currentFamilyProvider),
      combineAsync(ref.watch(stepsTodayProvider), ref.watch(stepsWeekProvider)),
    );

    return Scaffold(
      appBar: AppHeader(
        title: '함께 걷기',
        actions: [
          CircleIconButton(
            icon: Icons.tune_rounded,
            label: '함께 걷기 설정',
            background: Colors.transparent,
            onPressed: () => context.push(Routes.stepGoal),
          ),
        ],
      ),
      body: AsyncBody(
        value: data,
        onRetry: () => ref
          ..invalidate(stepsTodayProvider)
          ..invalidate(stepsWeekProvider),
        builder: (value) {
          final (family, (today, week)) = value;
          return ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              _TotalPanel(today: today),
              const SectionTitle('오늘 걸은 만큼'),
              for (final member in family.members)
                _MemberSteps(
                  member: member,
                  steps: today.byMember[member.id],
                  max: today.byMember.values.fold(1, (a, b) => a > b ? a : b),
                ),
              const SectionBand(margin: EdgeInsets.only(top: 16)),
              const SectionTitle('이번 주'),
              _WeekBars(week: week, goal: today.goal),
              const SectionBand(margin: EdgeInsets.only(top: 16)),
              const SectionTitle('같이 걷는 길'),
              _JourneyRow(journey: today.journey),
            ],
          );
        },
      ),
    );
  }
}

class _TotalPanel extends StatelessWidget {
  const _TotalPanel({required this.today});

  final StepsToday today;

  @override
  Widget build(BuildContext context) {
    final reached = today.remaining == 0;
    return SoftPanel(
      color: AppColors.successWeak,
      margin: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('오늘 우리 가족', style: AppText.caption),
          const SizedBox(height: 4),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: withComma(today.total), style: AppText.display),
                TextSpan(
                  text: ' / ${withComma(today.goal)}걸음',
                  style: AppText.body.copyWith(color: AppColors.grey600),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: today.ratio,
              minHeight: 10,
              color: AppColors.success,
              backgroundColor: AppColors.white,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            reached
                ? '오늘 목표를 다 채웠어요.'
                : '${withComma(today.remaining)}걸음 남았어요.',
            style: AppText.label.copyWith(color: AppColors.grey800),
          ),
        ],
      ),
    );
  }
}

class _MemberSteps extends StatelessWidget {
  const _MemberSteps({
    required this.member,
    required this.steps,
    required this.max,
  });

  final Member member;
  final int? steps;
  final int max;

  @override
  Widget build(BuildContext context) {
    final value = steps;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        spacing: 12,
        children: [
          Mascot(color: member.color, size: AppSizes.mascotSm),
          SizedBox(
            width: 64,
            child: Text(
              member.displayName,
              style: AppText.rowTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            child: value == null
                ? Text(
                    '공유 안 함',
                    style: AppText.caption.copyWith(color: AppColors.grey500),
                  )
                : ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: LinearProgressIndicator(
                      value: value / max,
                      minHeight: 10,
                      color: member.color.strong,
                      backgroundColor: AppColors.grey100,
                    ),
                  ),
          ),
          SizedBox(
            width: 64,
            child: Text(
              value == null ? '' : withComma(value),
              textAlign: TextAlign.right,
              style: AppText.label.copyWith(color: AppColors.grey800),
            ),
          ),
        ],
      ),
    );
  }
}

class _WeekBars extends StatelessWidget {
  const _WeekBars({required this.week, required this.goal});

  final List<WeekDay> week;
  final int goal;

  @override
  Widget build(BuildContext context) {
    final top = week.fold(goal, (a, day) => day.total > a ? day.total : a);
    final reachedDays = week.where((day) => day.reached).length;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '목표를 채운 날 $reachedDays일',
            style: AppText.label.copyWith(color: AppColors.grey700),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 132,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final day in week)
                  Expanded(
                    child: Semantics(
                      label: '${day.label}요일 ${withComma(day.total)}걸음',
                      excludeSemantics: true,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        spacing: 6,
                        children: [
                          Container(
                            width: 22,
                            height: 100 * day.total / top + 2,
                            decoration: BoxDecoration(
                              color: day.reached
                                  ? AppColors.success
                                  : AppColors.grey200,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          Text(day.label, style: AppText.small),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _JourneyRow extends StatelessWidget {
  const _JourneyRow({required this.journey});

  final Journey journey;

  @override
  Widget build(BuildContext context) {
    final percent = (journey.ratio * 100).round();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          Text(
            '${journey.from}에서 ${journey.to}까지 $percent% 왔어요',
            style: AppText.bodyStrong,
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: journey.ratio,
              minHeight: 8,
              color: AppColors.primary,
              backgroundColor: AppColors.primaryWeak,
            ),
          ),
          Row(
            children: [
              Text(journey.from, style: AppText.small),
              const Spacer(),
              Text(journey.to, style: AppText.small),
            ],
          ),
        ],
      ),
    );
  }
}
