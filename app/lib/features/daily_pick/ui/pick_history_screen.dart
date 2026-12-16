import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/data/async_combine.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../../family/data/family_models.dart';
import '../../family/family_providers.dart';
import '../daily_pick_providers.dart';
import '../data/daily_pick_models.dart';

/// 2-6. 지난 결과. 이번 달 뽑힌 횟수와 날짜별 결과.
class PickHistoryScreen extends ConsumerWidget {
  const PickHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = combineAsync(
      ref.watch(pickHistoryProvider),
      ref.watch(currentFamilyProvider),
    );

    return Scaffold(
      appBar: const AppHeader(title: '지난 결과'),
      body: AsyncBody(
        value: data,
        onRetry: () => ref.invalidate(pickHistoryProvider),
        builder: (data) => _HistoryBody(history: data.$1, family: data.$2),
      ),
    );
  }
}

class _HistoryBody extends StatelessWidget {
  const _HistoryBody({required this.history, required this.family});

  final PickHistory history;
  final Family family;

  @override
  Widget build(BuildContext context) {
    final ranking = history.countsByMember.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    if (history.entries.isEmpty) {
      // 결과는 가족이 오늘의 한 명을 고르면 쌓이므로, 고르러 가는 버튼을 둔다.
      return EmptyState(
        icon: FlatIconAsset.pick,
        message: '이 달에는 아직 결과가 없어요',
        actionLabel: '오늘의 한 명 고르기',
        onAction: () => context.push(Routes.dailyPick),
      );
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        SoftPanel(
          margin: const EdgeInsets.fromLTRB(20, 4, 20, 0),
          color: AppColors.primaryWeak,
          radius: AppSizes.radiusSheet,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: Column(
            spacing: 14,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${history.monthLabel}에 뽑힌 횟수',
                      style: AppText.headerTitle.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    '${history.days}번 중',
                    style: AppText.captionStrong.copyWith(
                      color: AppColors.primaryPressed,
                    ),
                  ),
                ],
              ),
              MemberStrip(
                itemWidth: 72,
                children: [
                  for (final entry in ranking)
                    MascotWithName(
                      color: family.memberById(entry.key).color,
                      name:
                          '${family.memberById(entry.key).displayName} ${entry.value}번',
                      size: AppSizes.mascotSm,
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const SectionTitle('날짜별 결과'),
        for (final entry in history.entries)
          NavRow(
            leading: Mascot(
              color: family.memberById(entry.winnerId).color,
              size: AppSizes.mascotSm,
            ),
            title: entry.question,
            titleStyle: AppText.rowTitle,
            subtitle:
                '${entry.dateLabel}, ${family.memberById(entry.winnerId).displayName} ${entry.votes}표',
            onTap: () => context.push(Routes.dailyPickResult(entry.dateKey)),
          ),
      ],
    );
  }
}
