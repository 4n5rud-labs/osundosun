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
import '../data/notification_models.dart';
import '../notification_providers.dart';

/// 2-8. 알림함. 안 읽은 소식은 연보라 바탕과 굵은 글씨.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    // 목록은 이미 불러온 상태(안 읽음 표시 포함)로 보여 주고, 서버에는 바로 읽음으로 알린다.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await ref.read(notificationRepositoryProvider).markAllRead();
      ref.invalidate(hasUnreadProvider);
    });
  }

  void _open(AppNotification item) {
    final route = switch (item.kind) {
      NotificationKind.newMember => Routes.nicknames,
      NotificationKind.pickOpen => Routes.dailyPick,
      NotificationKind.pickResult => Routes.dailyPickResult(item.targetId!),
      NotificationKind.status => Routes.familyStatus,
      NotificationKind.reaction => Routes.familyStatus,
      NotificationKind.photo => Routes.photoDetail(item.targetId!),
      NotificationKind.poll => Routes.poll(item.targetId!),
      NotificationKind.event => Routes.eventDetail(item.targetId!),
      NotificationKind.anniversary => Routes.anniversaries,
    };
    context.push(route);
  }

  @override
  Widget build(BuildContext context) {
    final data = combineAsync(
      ref.watch(inboxProvider),
      ref.watch(currentFamilyProvider),
    );

    return Scaffold(
      appBar: AppHeader(
        title: '알림',
        actions: [
          TextLink(
            label: '설정',
            color: AppColors.grey700,
            onPressed: () => context.push(Routes.notificationSettings),
          ),
        ],
      ),
      body: AsyncBody(
        value: data,
        onRetry: () => ref.invalidate(inboxProvider),
        builder: (data) {
          final (feed, family) = data;
          final items = feed.items;
          if (items.isEmpty) {
            return const _EmptyInbox();
          }

          final groups = <String, List<AppNotification>>{};
          for (final item in items) {
            groups.putIfAbsent(item.dayGroup, () => []).add(item);
          }

          return ListView(
            children: [
              for (final MapEntry(key: day, value: list) in groups.entries) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                  child: Text(day, style: AppText.captionStrong),
                ),
                for (final item in list)
                  _NotificationRow(
                    item: item,
                    family: family,
                    onTap: () => _open(item),
                  ),
              ],
              if (feed.hasMore)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: TextLink(
                      label: feed.loading ? '불러오는 중' : '이전 알림 더 보기',
                      color: AppColors.grey700,
                      onPressed: feed.loading
                          ? null
                          : () => ref.read(inboxProvider.notifier).loadMore(),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _NotificationRow extends StatelessWidget {
  const _NotificationRow({
    required this.item,
    required this.family,
    required this.onTap,
  });

  final AppNotification item;
  final Family family;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final actor = item.actorId == null
        ? null
        : family.memberById(item.actorId!);

    final Widget leading;
    if (item.kind == NotificationKind.pickResult ||
        item.kind == NotificationKind.pickOpen) {
      leading = const FlatIcon(FlatIconAsset.pick);
    } else if (actor != null) {
      leading = Mascot(color: actor.color, size: AppSizes.mascotSm);
    } else {
      leading = const FlatIcon(FlatIconAsset.bell);
    }

    return Material(
      color: item.unread ? AppColors.primaryTint : AppColors.white,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(
            spacing: 14,
            children: [
              leading,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 3,
                  children: [
                    Text(
                      item.title,
                      style: (item.unread ? AppText.rowTitle : AppText.row)
                          .copyWith(height: 1.4),
                    ),
                    Text(item.detail, style: AppText.caption),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyInbox extends StatelessWidget {
  const _EmptyInbox();

  @override
  Widget build(BuildContext context) {
    return const EmptyState(icon: FlatIconAsset.bell, message: '아직 새 소식이 없어요');
  }
}
