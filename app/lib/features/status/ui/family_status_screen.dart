import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../status_providers.dart';

/// 2-3. 지금 우리 가족. 상태마다 하트와 빠른 답장.
class FamilyStatusScreen extends ConsumerWidget {
  const FamilyStatusScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = ref.watch(memberStatusesProvider);

    return Scaffold(
      appBar: const AppHeader(title: '지금 우리 가족'),
      body: AsyncBody(
        value: rows,
        onRetry: () => ref.invalidate(familyStatusesProvider),
        builder: (list) => ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: AppSizes.pagePadding),
          itemCount: list.length,
          separatorBuilder: (_, _) =>
              const Divider(height: 1, color: AppColors.grey100),
          itemBuilder: (context, index) => _StatusRow(row: list[index]),
        ),
      ),
    );
  }
}

class _StatusRow extends ConsumerStatefulWidget {
  const _StatusRow({required this.row});

  final MemberWithStatus row;

  @override
  ConsumerState<_StatusRow> createState() => _StatusRowState();
}

class _StatusRowState extends ConsumerState<_StatusRow> {
  bool _hearted = false;
  String? _sentReply;

  Future<void> _heart() async {
    setState(() => _hearted = true);
    await ref.read(statusRepositoryProvider).sendHeart(widget.row.member.id);
    if (mounted) {
      showSuccessToast(context, '${widget.row.member.displayName}에게 하트를 보냈어요');
    }
  }

  Future<void> _reply(String text) async {
    setState(() => _sentReply = text);
    await ref
        .read(statusRepositoryProvider)
        .sendQuickReply(widget.row.member.id, text);
    if (mounted) {
      showSuccessToast(context, '"$text"를 보냈어요');
    }
  }

  @override
  Widget build(BuildContext context) {
    final member = widget.row.member;
    final status = widget.row.status;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 14,
            children: [
              Mascot(color: member.color, size: AppSizes.mascotSm + 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Row(
                      spacing: 6,
                      children: [
                        Text(member.displayName, style: AppText.bodyStrong),
                        Text(
                          status.updatedLabel,
                          style: AppText.small.copyWith(
                            color: AppColors.grey500,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      // 상태를 한 번도 안 올린 사람은 빈 줄 대신 이렇게 보인다(memberStatusesProvider가 채움).
                      status.options.isEmpty ? '아직 상태를 안 올렸어요' : status.summary,
                      style: AppText.row.copyWith(
                        color: status.options.isEmpty
                            ? AppColors.grey500
                            : AppColors.grey800,
                      ),
                    ),
                    if (status.note != null)
                      Text(
                        status.note!,
                        style: AppText.label.copyWith(
                          color: AppColors.grey900,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                  ],
                ),
              ),
              if (member.isMe)
                SelectChip(
                  label: status.options.isEmpty ? '올리기' : '바꾸기',
                  small: true,
                  selected: false,
                  onTap: () => context.push(Routes.statusPicker),
                )
              // 올린 상태가 없으면 하트를 보낼 대상이 없어 버튼을 두지 않는다.
              else if (status.options.isNotEmpty)
                CircleIconButton(
                  icon: _hearted
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  label: '${member.displayName}에게 하트',
                  background: AppColors.heartWeak,
                  foreground: AppColors.heart,
                  onPressed: _hearted ? null : _heart,
                ),
            ],
          ),
          if (status.quickReplies.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 58),
              child: ChipWrap(
                spacing: 6,
                children: [
                  for (final reply in status.quickReplies)
                    SelectChip(
                      label: reply,
                      small: true,
                      selected: _sentReply == reply,
                      onTap: _sentReply == null ? () => _reply(reply) : null,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
