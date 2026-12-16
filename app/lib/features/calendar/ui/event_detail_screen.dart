import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/data/async_combine.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/util/date_format.dart';
import '../../../core/widgets/widgets.dart';
import '../../family/data/family_models.dart';
import '../../family/family_providers.dart';
import '../calendar_providers.dart';
import '../data/calendar_models.dart';

/// 3-2. 일정 상세: 정보, 함께하는 사람, 댓글.
class EventDetailScreen extends ConsumerStatefulWidget {
  const EventDetailScreen({super.key, required this.eventId});

  final String eventId;

  @override
  ConsumerState<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends ConsumerState<EventDetailScreen> {
  final _comment = TextEditingController();

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _comment.text.trim();
    if (text.isEmpty) {
      return;
    }
    _comment.clear();
    await ref.read(calendarRepositoryProvider).addComment(widget.eventId, text);
    ref.invalidate(eventProvider(widget.eventId));
  }

  Future<void> _setAttendance(AttendState state) async {
    await ref
        .read(calendarRepositoryProvider)
        .setMyAttendance(widget.eventId, state);
    ref.invalidate(eventProvider(widget.eventId));
  }

  @override
  Widget build(BuildContext context) {
    final data = combineAsync(
      ref.watch(eventProvider(widget.eventId)),
      ref.watch(currentFamilyProvider),
    );

    return Scaffold(
      appBar: AppHeader(
        actions: [
          if (data.hasValue && data.requireValue.$1.isFamily)
            IconButton(
              tooltip: '고치기',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => context.push(Routes.eventEdit(widget.eventId)),
            ),
        ],
      ),
      body: AsyncBody(
        value: data,
        onRetry: () => ref.invalidate(eventProvider(widget.eventId)),
        builder: (data) {
          final (event, family) = data;
          return Column(
            children: [
              Expanded(child: _content(event, family)),
              _CommentBar(
                controller: _comment,
                onSend: _send,
                onPhoto: () => context.push(Routes.photoUpload),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _content(CalendarEvent event, Family family) {
    final me = event.attendance
        .where((a) => a.memberId == family.me.id)
        .firstOrNull;
    final when = event.allDay
        ? '하루 종일'
        : KDate.timeRange(event.start, event.end);

    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              Row(
                spacing: 6,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: eventColor(event, family),
                      shape: BoxShape.circle,
                    ),
                  ),
                  Text(
                    eventOwnerLabel(event, family),
                    style: AppText.captionStrong,
                  ),
                ],
              ),
              Text(event.title, style: AppText.title),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _InfoLine(
          icon: Icons.schedule_rounded,
          text: '${KDate.monthDayWeekday(event.start)}\n$when',
        ),
        if (event.location != null)
          _InfoLine(icon: Icons.place_outlined, text: event.location!),
        if (event.reminders.isNotEmpty || event.repeat != RepeatRule.none)
          _InfoLine(
            icon: Icons.notifications_none_rounded,
            text: [
              if (event.reminders.isNotEmpty)
                '${event.reminders.map((r) => r.label).join('과 ')}에 알림',
              if (event.repeat != RepeatRule.none) '${event.repeat.label} 반복',
            ].join(', '),
          ),
        if (event.hasWishlist)
          _InfoLine(
            icon: Icons.card_giftcard_rounded,
            text: '위시리스트 보기',
            onTap: () => context.push(Routes.wishlist),
          ),
        if (event.attendance.isNotEmpty) ...[
          const SectionBand(),
          const SizedBox(height: 8),
          const SectionTitle('함께하는 사람', small: true),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: MemberStrip(
              children: [
                // 가족을 나간 사람은 더 올 수 없으니 참석 줄에서 뺀다(댓글은 남겨 둔다).
                for (final a in event.attendance.where(
                  (a) => family.members.any((m) => m.id == a.memberId),
                ))
                  MascotWithName(
                    color: family.memberById(a.memberId).color,
                    name: family.memberById(a.memberId).displayName,
                    caption: a.state.label,
                    size: AppSizes.mascotSm,
                  ),
              ],
            ),
          ),
          if (me != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: ChipWrap(
                children: [
                  for (final state in AttendState.values)
                    SelectChip(
                      label: state.label,
                      small: true,
                      selected: me.state == state,
                      onTap: () => _setAttendance(state),
                    ),
                ],
              ),
            ),
        ],
        const SectionBand(),
        const SizedBox(height: 8),
        SectionTitle('댓글 ${event.comments.length}', small: true),
        for (final comment in event.comments)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                Mascot(
                  color: family.memberById(comment.authorId).color,
                  size: 32,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        '${family.memberById(comment.authorId).displayName}  ${comment.timeLabel}',
                        style: AppText.captionStrong,
                      ),
                      Text(comment.text, style: AppText.row),
                    ],
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 16),
      ],
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text, this.onTap});

  final IconData icon;
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Icon(icon, size: 20, color: AppColors.grey500),
            Expanded(
              child: Text(
                text,
                style: AppText.row.copyWith(
                  color: onTap == null ? AppColors.grey900 : AppColors.primary,
                  fontWeight: onTap == null ? FontWeight.w400 : FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CommentBar extends StatelessWidget {
  const _CommentBar({
    required this.controller,
    required this.onSend,
    required this.onPhoto,
  });

  final TextEditingController controller;
  final VoidCallback onSend;
  final VoidCallback onPhoto;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.grey100)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Row(
            spacing: 4,
            children: [
              Expanded(
                child: FilledField(
                  controller: controller,
                  hint: '댓글 남기기',
                  background: AppColors.grey100,
                  semanticLabel: '댓글',
                  trailing: IconButton(
                    tooltip: '보내기',
                    onPressed: onSend,
                    icon: const Icon(
                      Icons.arrow_upward_rounded,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
              CircleIconButton(
                icon: Icons.add_photo_alternate_outlined,
                label: '이 날 사진 올리기',
                size: 44,
                onPressed: onPhoto,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
