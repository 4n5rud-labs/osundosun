import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../../family/data/family_models.dart';
import '../../family/family_providers.dart';
import 'onboarding_frame.dart';

/// 1-3. 가족 초대. 설정에서 열면 진행 막대 없이 닫기만 있다.
///
/// 초대는 링크 하나다(결정 2026-11-04). 링크를 카톡으로 보내면 받은 사람은 누르기만 하면 된다.
/// 화면에는 링크 대신 "언제까지 쓸 수 있는지"만 크게 보여 준다. 긴 주소는 읽을 일이 없고, 보내기와 복사만 하면 되기 때문이다.
class InviteFamilyScreen extends ConsumerWidget {
  const InviteFamilyScreen({super.key, this.onboarding = true});

  final bool onboarding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final link = ref.watch(inviteLinkProvider);
    final family = ref.watch(currentFamilyProvider).value;
    final joinedIds =
        ref.watch(currentInviteProvider).value?.joinedMemberIds ?? const [];
    final joined = family == null
        ? const <Member>[]
        : joinedIds.map(family.memberById).toList();

    Future<void> share(InviteLink link) async {
      await SharePlus.instance.share(
        ShareParams(
          text:
              '오손도손에서 우리 가족과 함께해요.\n'
              '아래 링크를 누르면 바로 들어올 수 있어요. 내일 이맘때까지 쓸 수 있어요.\n'
              '${link.url}',
        ),
      );
    }

    void next() {
      if (onboarding) {
        context.go(Routes.onboardingNicknames);
      } else {
        context.pop();
      }
    }

    return OnboardingFrame(
      step: onboarding ? 2 : null,
      leading: onboarding ? HeaderLeading.none : HeaderLeading.back,
      title: '가족을\n초대해요',
      subtitle: '초대 링크를 가족 단톡방에 보내 주세요.',
      actions: [
        PillButton(label: onboarding ? '다음' : '다 했어요', onPressed: next),
        if (onboarding)
          PillButton(label: '나중에', tone: ButtonTone.neutral, onPressed: next),
      ],
      children: [
        AsyncBody(
          value: link,
          onRetry: () => ref.invalidate(inviteLinkProvider),
          skeletonRows: 1,
          builder: (link) => _LinkPanel(
            link: link,
            onExpired: () => ref
              ..invalidate(currentInviteProvider)
              ..invalidate(inviteLinkProvider),
            onRefresh: () => ref.invalidate(currentInviteProvider),
          ),
        ),
        const SizedBox(height: 12),
        PillButton(
          label: '카톡으로 초대하기',
          tone: ButtonTone.kakao,
          small: true,
          onPressed: link.value == null ? null : () => share(link.value!),
        ),
        if (joined.isNotEmpty) ...[
          const SizedBox(height: 28),
          const FieldLabel('이 링크로 들어온 가족'),
          const SizedBox(height: 4),
          for (final member in joined) _JoinedRow(member: member),
        ],
      ],
    );
  }
}

class _LinkPanel extends StatefulWidget {
  const _LinkPanel({
    required this.link,
    required this.onExpired,
    required this.onRefresh,
  });

  final InviteLink link;
  final VoidCallback onExpired;

  /// 10초마다 불러서 누가 들어왔는지 다시 받는다.
  final VoidCallback onRefresh;

  @override
  State<_LinkPanel> createState() => _LinkPanelState();
}

class _LinkPanelState extends State<_LinkPanel> {
  late Timer _timer;
  bool _expired = false;
  int _ticks = 0;

  @override
  void initState() {
    super.initState();
    _tick();
    // 24시간짜리라 초 단위로 셀 필요는 없지만, 들어온 사람 목록을 10초마다 새로 받으려고 타이머를 둔다.
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  void _tick() {
    _ticks++;
    if (_ticks % 10 == 0) {
      widget.onRefresh();
    }
    final expired = !widget.link.expiresAt.isAfter(DateTime.now());
    if (expired != _expired) {
      setState(() => _expired = expired);
    }
  }

  /// "내일 오후 3:20까지"처럼 보여 준다. 링크는 24시간이라 오늘이거나 내일이다.
  String get _until {
    final at = widget.link.expiresAt.toLocal();
    final now = DateTime.now();
    final sameDay =
        at.year == now.year && at.month == now.month && at.day == now.day;
    final day = sameDay ? '오늘' : '내일';
    final half = at.hour < 12 ? '오전' : '오후';
    final hour = at.hour % 12 == 0 ? 12 : at.hour % 12;
    final minute = at.minute.toString().padLeft(2, '0');
    return '$day $half $hour:$minute까지';
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.link.url));
    if (mounted) {
      showSuccessToast(context, '초대 링크를 복사했어요');
    }
  }

  @override
  Widget build(BuildContext context) {
    return SoftPanel(
      padding: const EdgeInsets.fromLTRB(20, 20, 12, 20),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(
                  _expired ? '시간이 지났어요' : _until,
                  style: AppText.title.copyWith(
                    color: _expired ? AppColors.grey400 : AppColors.grey900,
                  ),
                ),
                Text(
                  _expired ? '새 링크를 받아 보내 주세요' : '이 시간까지 여러 명이 쓸 수 있어요',
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          if (_expired)
            TextLink(label: '새로 받기', bold: true, onPressed: widget.onExpired)
          else
            TextLink(label: '링크 복사', bold: true, onPressed: _copy),
        ],
      ),
    );
  }
}

class _JoinedRow extends StatelessWidget {
  const _JoinedRow({required this.member});

  final Member member;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.rowTwoLine),
      child: Row(
        spacing: 12,
        children: [
          Mascot(color: member.color, size: AppSizes.mascotSm),
          Expanded(child: Text(member.realName, style: AppText.rowTitle)),
          Text(
            '들어왔어요',
            style: AppText.label.copyWith(color: AppColors.success),
          ),
        ],
      ),
    );
  }
}
