import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/data/async_combine.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/util/date_format.dart';
import '../../../core/util/korean.dart';
import '../../../core/widgets/widgets.dart';
import '../../family/data/family_models.dart';
import '../../family/family_providers.dart';
import '../data/poll_models.dart';
import '../poll_providers.dart';

/// 5-9. 가족 투표 목록. 하는 중, 끝난 투표.
class PollListScreen extends ConsumerWidget {
  const PollListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = combineAsync(
      ref.watch(currentFamilyProvider),
      ref.watch(pollsProvider),
    );

    return Scaffold(
      appBar: AppHeader(
        title: '가족 투표',
        actions: [
          CircleIconButton(
            icon: Icons.add_rounded,
            label: '투표 만들기',
            background: Colors.transparent,
            foreground: AppColors.grey900,
            onPressed: () => context.push(Routes.pollCreate),
          ),
        ],
      ),
      body: AsyncBody(
        value: data,
        onRetry: () => ref.invalidate(pollsProvider),
        builder: (value) {
          final (family, polls) = value;
          final open = polls.where((poll) => !poll.closed).toList();
          final closed = polls.where((poll) => poll.closed).toList();
          if (polls.isEmpty) {
            return _Empty(onCreate: () => context.push(Routes.pollCreate));
          }
          return ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              if (open.isNotEmpty) ...[
                const SectionTitle('하는 중'),
                for (final poll in open) _PollRow(poll: poll, family: family),
              ],
              if (closed.isNotEmpty) ...[
                const SectionBand(margin: EdgeInsets.only(top: 12)),
                const SectionTitle('끝난 투표'),
                for (final poll in closed) _PollRow(poll: poll, family: family),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// "엄마, 3명 투표, 11월 5일까지"
String pollMeta(Poll poll, Family family) {
  final parts = [
    family.memberById(poll.createdById).displayName,
    '${poll.voterIds.length}명 투표',
  ];
  final deadline = poll.deadline;
  final decided = poll.decidedOption;
  if (decided != null) {
    parts.add('${withJosa(decided.label, Josa.euroRo)} 정함');
  } else if (poll.closed) {
    parts.add('끝남');
  } else if (deadline != null) {
    parts.add('${KDate.monthDay(deadline)}까지');
  }
  return parts.join(', ');
}

class _PollRow extends StatelessWidget {
  const _PollRow({required this.poll, required this.family});

  final Poll poll;
  final Family family;

  @override
  Widget build(BuildContext context) {
    final waitingOnMe = !poll.closed && poll.notVotedIds.contains(family.me.id);
    final winners = poll.closed && poll.topCount > 0
        ? poll.options
              .where((option) => option.voterIds.length == poll.topCount)
              .map((option) => option.label)
              .join(', ')
        : null;

    return InkWell(
      onTap: () => context.push(Routes.poll(poll.id)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.rowTwoLine),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Row(
            spacing: 12,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(poll.question, style: AppText.rowTitle),
                    Text(
                      winners == null
                          ? pollMeta(poll, family)
                          : '${withJosa(winners, Josa.euroRo)} 정해졌어요',
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
              if (waitingOnMe) const TodoPill('아직 안 했어요'),
            ],
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: FlatIconAsset.vote,
      message: '가족에게 물어볼 게 있나요?',
      actionLabel: '투표 만들기',
      onAction: onCreate,
    );
  }
}
