import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/data/async_combine.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/util/korean.dart';
import '../../../core/widgets/widgets.dart';
import '../../family/data/family_models.dart';
import '../../family/family_providers.dart';
import '../daily_pick_providers.dart';
import '../data/daily_pick_models.dart';

/// 2-5. 오늘의 한 명 결과.
class DailyPickResultScreen extends ConsumerWidget {
  const DailyPickResultScreen({super.key, required this.dateKey});

  final String dateKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = combineAsync(
      ref.watch(pickResultProvider(dateKey)),
      ref.watch(currentFamilyProvider),
    );

    return Scaffold(
      appBar: const AppHeader(title: '오늘의 한 명'),
      body: AsyncBody(
        value: data,
        onRetry: () => ref.invalidate(pickResultProvider(dateKey)),
        builder: (data) => _ResultBody(result: data.$1, family: data.$2),
      ),
    );
  }
}

class _ResultBody extends StatelessWidget {
  const _ResultBody({required this.result, required this.family});

  final PickResult result;
  final Family family;

  @override
  Widget build(BuildContext context) {
    final winner = family.memberById(result.winner.memberId);
    final maxVotes = result.winner.voterIds.length;

    return Column(
      children: [
        Expanded(
          child: ListView(
            children: [
              SoftPanel(
                margin: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                color: AppColors.primaryWeak,
                radius: AppSizes.radiusSheet,
                padding: const EdgeInsets.all(20),
                child: Row(
                  spacing: 16,
                  children: [
                    Mascot(
                      color: winner.color,
                      size: AppSizes.mascotMd + 10,
                      pose: MascotPose.celebrate,
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 4,
                        children: [
                          Text(
                            result.question,
                            style: AppText.captionStrong.copyWith(
                              color: AppColors.primaryPressed,
                            ),
                          ),
                          Text(
                            '${winner.displayName}, ${result.totalCount}명 중 $maxVotes표',
                            style: AppText.title,
                          ),
                        ],
                      ),
                    ),
                    const FlatIcon(FlatIconAsset.pick, size: 52),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              for (final vote in result.votes)
                _VoteRow(
                  member: family.memberById(vote.memberId),
                  voters: vote.voterIds.map(family.memberById).toList(),
                  ratio: result.totalCount == 0
                      ? 0
                      : vote.voterIds.length / result.totalCount,
                  isWinner: vote == result.winner,
                ),
              if (result.reasons.isNotEmpty) ...[
                const SectionBand(),
                const SizedBox(height: 8),
                const SectionTitle('왜 골랐냐면', small: true),
                for (final reason in result.reasons)
                  _ReasonRow(
                    voter: family.memberById(reason.voterId),
                    text: reason.text,
                  ),
              ],
              SoftPanel(
                margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                onTap: () => context.push(Routes.familyStatus),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 2,
                        children: [
                          Text(
                            '뽑힌 ${winner.displayName}에게',
                            style: AppText.caption,
                          ),
                          const Text('하트와 한마디 보내기', style: AppText.rowTitle),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.grey400,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${withJosa(winner.displayName, Josa.eunNeun)} 이번 달에 '
                    '"오늘의 한 명"으로 ${result.winnerMonthCount}번째 뽑혔어요.',
                    style: AppText.caption,
                  ),
                ),
                TextLink(
                  label: '지난 결과',
                  bold: true,
                  color: AppColors.primary,
                  onPressed: () => context.push(Routes.pickHistory),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _VoteRow extends StatelessWidget {
  const _VoteRow({
    required this.member,
    required this.voters,
    required this.ratio,
    required this.isWinner,
  });

  final Member member;
  final List<Member> voters;
  final double ratio;
  final bool isWinner;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${member.displayName}, ${voters.length}표',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Row(
          spacing: 12,
          children: [
            Mascot(color: member.color, size: AppSizes.mascotSm),
            Expanded(
              child: Column(
                spacing: 6,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          member.displayName,
                          style: AppText.rowTitle,
                        ),
                      ),
                      for (final voter in voters)
                        Padding(
                          padding: const EdgeInsets.only(left: 2),
                          child: Mascot(
                            color: voter.color,
                            size: AppSizes.mascotXs,
                          ),
                        ),
                    ],
                  ),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: ratio,
                      minHeight: 8,
                      backgroundColor: AppColors.grey100,
                      color: isWinner ? AppColors.primary : AppColors.grey400,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReasonRow extends StatelessWidget {
  const _ReasonRow({required this.voter, required this.text});

  final Member voter;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          Mascot(color: voter.color, size: 32),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 3,
              children: [
                Text(
                  voter.displayName,
                  style: AppText.captionStrong.copyWith(
                    color: AppColors.grey900,
                  ),
                ),
                Text(text, style: AppText.row),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
