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

/// 2-4. 오늘의 한 명 고르기.
class DailyPickScreen extends ConsumerStatefulWidget {
  const DailyPickScreen({super.key, this.preselectedMemberId});

  /// 홈 카드에서 캐릭터를 눌러 들어오면 그 사람이 골라진 채로 연다.
  final String? preselectedMemberId;

  @override
  ConsumerState<DailyPickScreen> createState() => _DailyPickScreenState();
}

class _DailyPickScreenState extends ConsumerState<DailyPickScreen>
    with SavingGuard {
  late String? _pickedId = widget.preselectedMemberId;
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _submit(DailyPick pick) async {
    await whileSaving(() async {
      await ref
          .read(dailyPickRepositoryProvider)
          .vote(memberId: _pickedId!, reason: _reason.text);
      ref.invalidate(todayPickProvider);
      if (!mounted) {
        return;
      }
      context.pushReplacement(Routes.dailyPickResult(pick.dateKey));
    });
  }

  @override
  Widget build(BuildContext context) {
    final pick = ref.watch(todayPickProvider);
    final family = ref.watch(currentFamilyProvider);

    return Scaffold(
      appBar: const AppHeader(leading: HeaderLeading.close),
      body: AsyncBody(
        value: combineAsync(pick, family),
        onRetry: () {
          ref.invalidate(todayPickProvider);
          ref.invalidate(currentFamilyProvider);
        },
        builder: (data) => _body(data.$1, data.$2),
      ),
    );
  }

  Widget _body(DailyPick pick, Family family) {
    final picked = _pickedId == null ? null : family.memberById(_pickedId!);

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.formPadding,
            ),
            children: [
              const FlatIcon(FlatIconAsset.pick, size: 72),
              const SizedBox(height: 8),
              Text(
                '${pick.dateLabel}의 한 명',
                style: AppText.captionStrong.copyWith(color: AppColors.primary),
              ),
              const SizedBox(height: 8),
              Text(pick.question, style: AppText.display),
              const SizedBox(height: 8),
              Text(
                '${pick.totalCount}명 중 ${pick.pickedCount}명이 골랐어요. '
                '자정이 지나면 새 질문으로 바뀌어요.',
                style: AppText.label.copyWith(
                  color: AppColors.grey600,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 24),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.25,
                children: [
                  for (final member in family.members)
                    _PickCard(
                      member: member,
                      selected: member.id == _pickedId,
                      onTap: () => setState(() => _pickedId = member.id),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              FilledField(
                controller: _reason,
                hint: '왜? 한마디 (선택)',
                semanticLabel: '왜 골랐는지',
              ),
            ],
          ),
        ),
        BottomActionBar(
          children: [
            PillButton(
              label: picked == null
                  ? '한 명을 골라 주세요'
                  : '${picked.displayName} 고르기',
              loading: saving,
              onPressed: picked == null ? null : () => _submit(pick),
            ),
          ],
        ),
      ],
    );
  }
}

class _PickCard extends StatelessWidget {
  const _PickCard({
    required this.member,
    required this.selected,
    required this.onTap,
  });

  final Member member;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      label: member.displayName,
      excludeSemantics: true,
      child: Material(
        color: selected ? AppColors.primaryWeak : AppColors.grey50,
        borderRadius: BorderRadius.circular(AppSizes.radiusPanel),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 10,
                  children: [
                    Mascot(color: member.color, size: AppSizes.mascotMd),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        member.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.bodyStrong,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                const Positioned(
                  top: 12,
                  right: 12,
                  child: CheckDot(selected: true),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
