import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/data/async_combine.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/util/korean.dart';
import '../../../core/widgets/widgets.dart';
import '../../family/data/family_models.dart';
import '../../family/family_providers.dart';
import '../data/poll_models.dart';
import '../poll_providers.dart';
import 'poll_list_screen.dart';

/// 5-10. 투표하기. 끝난 투표는 결과만 보인다.
class PollScreen extends ConsumerWidget {
  const PollScreen({super.key, required this.pollId});

  final String pollId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = combineAsync(
      ref.watch(currentFamilyProvider),
      ref.watch(pollProvider(pollId)),
    );

    final value = data.value;
    final isMine = value != null && value.$2.createdById == value.$1.me.id;

    Future<void> menu() async {
      final picked = await showActionSheet(
        context,
        title: '내가 연 투표',
        actions: const [SheetAction('투표 지우기', danger: true)],
      );
      if (picked == null || !context.mounted) {
        return;
      }
      final ok = await showConfirmDialog(
        context,
        title: '투표를 지울까요?',
        message: '선택지와 표가 모두 사라져요.',
        confirmLabel: '지우기',
      );
      if (!ok) {
        return;
      }
      await ref.read(pollRepositoryProvider).delete(pollId);
      invalidatePolls(ref);
      if (!context.mounted) {
        return;
      }
      showSuccessToast(context, '투표를 지웠어요');
      context.pop();
    }

    return Scaffold(
      appBar: AppHeader(
        title: '가족 투표',
        actions: [
          if (isMine)
            IconButton(
              tooltip: '투표 관리',
              icon: const Icon(Icons.more_horiz_rounded),
              onPressed: menu,
            ),
        ],
      ),
      body: AsyncBody(
        value: data,
        onRetry: () => ref.invalidate(pollProvider(pollId)),
        builder: (value) {
          final (family, poll) = value;
          // 표가 바뀌면 새 Poll이 오므로, 고른 상태도 key로 새로 만든다.
          return _PollBody(
            key: ValueKey(poll.votesOf(family.me.id).join(',')),
            poll: poll,
            family: family,
          );
        },
      ),
    );
  }
}

class _PollBody extends ConsumerStatefulWidget {
  const _PollBody({super.key, required this.poll, required this.family});

  final Poll poll;
  final Family family;

  @override
  ConsumerState<_PollBody> createState() => _PollBodyState();
}

class _PollBodyState extends ConsumerState<_PollBody> with SavingGuard {
  late final Set<String> _mine = widget.poll.votesOf(widget.family.me.id);
  late Set<String> _picked = {..._mine};
  final _newOption = TextEditingController();
  bool _adding = false;
  bool _nudged = false;

  Poll get _poll => widget.poll;

  bool get _changed =>
      _picked.length != _mine.length || !_picked.containsAll(_mine);

  @override
  void dispose() {
    _newOption.dispose();
    super.dispose();
  }

  void _toggle(PollOption option) {
    setState(() {
      if (!_poll.multiple) {
        _picked = {option.id};
        return;
      }
      if (!_picked.remove(option.id)) {
        _picked.add(option.id);
      }
    });
  }

  Future<void> _vote() async {
    await whileSaving(() async {
      await ref.read(pollRepositoryProvider).vote(_poll.id, _picked);
      invalidatePolls(ref);
      if (mounted) {
        showSuccessToast(context, _mine.isEmpty ? '투표했어요' : '표를 바꿨어요');
      }
    });
  }

  Future<void> _addOption() async {
    final label = _newOption.text.trim();
    if (label.isEmpty) {
      return;
    }
    await ref.read(pollRepositoryProvider).addOption(_poll.id, label);
    _newOption.clear();
    setState(() => _adding = false);
    invalidatePolls(ref);
  }

  Future<void> _nudge() async {
    await ref.read(pollRepositoryProvider).nudge(_poll.id);
    setState(() => _nudged = true);
    if (mounted) {
      showSuccessToast(context, '아직 안 한 가족에게 알렸어요');
    }
  }

  Future<void> _close() async {
    final ok = await showConfirmDialog(
      context,
      title: '투표를 끝낼까요?',
      message: '끝내면 더는 표를 바꿀 수 없어요.',
      confirmLabel: '끝내기',
    );
    if (!ok) {
      return;
    }
    await ref.read(pollRepositoryProvider).close(_poll.id);
    invalidatePolls(ref);
  }

  Future<void> _decide() async {
    final options = _poll.options;
    final picked = await showActionSheet(
      context,
      title: '어떤 걸로 정할까요?',
      actions: [
        for (final option in options)
          SheetAction('${option.label} (${option.voterIds.length}표)'),
      ],
    );
    if (picked == null) {
      return;
    }
    await ref.read(pollRepositoryProvider).decide(_poll.id, options[picked].id);
    invalidatePolls(ref);
    if (mounted) {
      showSuccessToast(
        context,
        '${withJosa(options[picked].label, Josa.euroRo)} 정했다고 가족에게 알렸어요',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final family = widget.family;
    final closed = _poll.closed;
    final notVoted = _poll.notVotedIds.map(family.memberById).toList();
    final isMine = _poll.createdById == family.me.id;
    final decided = _poll.decidedOption;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 6,
                  children: [
                    Text(_poll.question, style: AppText.title),
                    if (decided != null)
                      Text(
                        '${withJosa(decided.label, Josa.euroRo)} 정했어요',
                        style: AppText.bodyStrong.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                    Text(
                      [
                        pollMeta(_poll, family),
                        if (_poll.multiple && !closed) '여러 개 고를 수 있어요',
                      ].join(', '),
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              for (final option in _poll.options)
                _OptionRow(
                  option: option,
                  family: family,
                  selected: _picked.contains(option.id),
                  top: decided == null
                      ? _poll.topCount > 0 &&
                            option.voterIds.length == _poll.topCount
                      : decided.id == option.id,
                  closed: closed,
                  onTap: closed ? null : () => _toggle(option),
                ),
              if (!closed && _poll.allowAdd)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                  child: _adding
                      ? FilledField(
                          controller: _newOption,
                          hint: '선택지 이름',
                          semanticLabel: '새 선택지',
                          trailing: TextLink(
                            label: '더하기',
                            bold: true,
                            onPressed: _addOption,
                          ),
                        )
                      : Align(
                          alignment: Alignment.centerLeft,
                          child: TextLink(
                            label: '선택지 더하기',
                            leading: Icons.add_rounded,
                            onPressed: () => setState(() => _adding = true),
                          ),
                        ),
                ),
              if (!closed && notVoted.isNotEmpty) ...[
                const SectionBand(margin: EdgeInsets.only(top: 20)),
                SectionTitle(
                  '아직 안 한 가족',
                  trailing: TextLink(
                    label: _nudged ? '알렸어요' : '콕 찌르기',
                    bold: true,
                    onPressed: _nudged ? null : _nudge,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Wrap(
                    spacing: 16,
                    runSpacing: 12,
                    children: [
                      for (final member in notVoted)
                        MascotWithName(
                          color: member.color,
                          name: member.displayName,
                          size: AppSizes.mascotSm,
                        ),
                    ],
                  ),
                ),
              ],
              if (!closed && isMine) ...[
                const SizedBox(height: 28),
                Center(
                  child: TextLink(
                    label: '투표 끝내기',
                    color: AppColors.grey600,
                    onPressed: _close,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (closed && isMine)
          BottomActionBar(
            children: [
              PillButton(
                label: decided == null ? '결과 정하기' : '결과 바꾸기',
                tone: decided == null ? ButtonTone.primary : ButtonTone.neutral,
                onPressed: _decide,
              ),
            ],
          ),
        if (!closed)
          BottomActionBar(
            children: [
              PillButton(
                label: _mine.isEmpty
                    ? '투표하기'
                    : (_picked.isEmpty ? '표 거두기' : '다시 투표하기'),
                loading: saving,
                onPressed: _changed ? _vote : null,
              ),
            ],
          ),
      ],
    );
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.option,
    required this.family,
    required this.selected,
    required this.top,
    required this.closed,
    required this.onTap,
  });

  final PollOption option;
  final Family family;
  final bool selected;
  final bool top;
  final bool closed;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final voters = option.voterIds.map(family.memberById).toList();
    final addedBy = option.addedById == null
        ? null
        : family.memberById(option.addedById!).displayName;
    final highlight = closed ? top : selected;

    return Semantics(
      selected: selected,
      button: onTap != null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
        child: Material(
          color: highlight ? AppColors.primaryWeak : AppColors.grey50,
          borderRadius: BorderRadius.circular(AppSizes.radiusInput),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppSizes.radiusInput),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Row(
                spacing: 12,
                children: [
                  if (!closed) CheckDot(selected: selected),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        Text(
                          option.label,
                          style: AppText.rowTitle.copyWith(
                            color: highlight
                                ? AppColors.primary
                                : AppColors.grey900,
                          ),
                        ),
                        if (addedBy != null)
                          Text(
                            '${withJosa(addedBy, Josa.iGa)} 더했어요',
                            style: AppText.small,
                          ),
                      ],
                    ),
                  ),
                  for (final voter in voters.take(4))
                    Mascot(
                      color: voter.color,
                      size: AppSizes.mascotXs,
                      semanticLabel: voter.displayName,
                    ),
                  SizedBox(
                    width: 28,
                    child: Text(
                      '${voters.length}',
                      textAlign: TextAlign.right,
                      style: AppText.bodyStrong.copyWith(
                        color: highlight
                            ? AppColors.primary
                            : AppColors.grey700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
