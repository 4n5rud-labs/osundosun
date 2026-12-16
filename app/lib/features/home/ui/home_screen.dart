import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/model/mascot_color.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../../album/album_providers.dart';
import '../../album/ui/album_photo.dart';
import '../../calendar/calendar_providers.dart';
import '../../calendar/ui/calendar_screen.dart';
import '../../daily_pick/daily_pick_providers.dart';
import '../../daily_pick/data/daily_pick_models.dart';
import '../../family/data/family_models.dart';
import '../../family/family_providers.dart';
import '../../notifications/notification_providers.dart';
import '../../status/status_providers.dart';
import 'family_switch_sheet.dart';

/// 2-1, 2-7. 홈: 지금 우리 가족, 오늘의 한 명, 오늘 가족 일정, 오늘의 한 장.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref
      ..invalidate(familyStatusesProvider)
      ..invalidate(todayPickProvider)
      ..invalidate(todayEventsProvider)
      ..invalidate(todayPicksProvider)
      ..invalidate(hasUnreadProvider);
    await ref.read(familyStatusesProvider.future);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final family = ref.watch(currentFamilyProvider);
    final hasUnread = ref.watch(hasUnreadProvider).value ?? false;

    void openBell() => context.push(Routes.notifications);
    final familyName = family.value?.name ?? '';

    return Scaffold(
      // 홈 상단은 로고 바(2026-11-05). 먼지 셋과 앱 이름, 오른쪽에 가족 이름 칩과 알림.
      appBar: TabHeader(
        title: const _LogoMark(),
        actions: [
          // 가족을 불러오기 전에는 빈 칩이 보이지 않게 뺀다.
          if (familyName.isNotEmpty)
            _FamilyChip(
              name: familyName,
              onTap: () => showFamilySwitchSheet(context),
            ),
          BellButton(hasNew: hasUnread, onPressed: openBell),
        ],
      ),
      body: AsyncBody(
        value: family,
        onRetry: () => ref.invalidate(currentFamilyProvider),
        builder: (family) => RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => _refresh(ref),
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              const _NowRow(),
              _PickCard(family: family),
              _TodayEvents(family: family),
              const SectionBand(),
              _TodayPhotos(family: family),
            ],
          ),
        ),
      ),
    );
  }
}

class _NowRow extends ConsumerWidget {
  const _NowRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = ref.watch(memberStatusesProvider);

    return Column(
      children: [
        SectionTitle(
          '지금 우리 가족',
          trailing: TextLink(
            label: '전체 보기',
            onPressed: () => context.push(Routes.familyStatus),
          ),
        ),
        SizedBox(
          // 캐릭터 54 + 이름 + 상태 두 줄. 글씨가 커지면 같이 늘어난다.
          height: 72 + MediaQuery.textScalerOf(context).scale(40),
          child: AsyncBody(
            value: rows,
            skeletonRows: 1,
            onRetry: () => ref.invalidate(familyStatusesProvider),
            builder: (rows) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: MemberStrip(
                itemWidth: 72,
                children: [
                  for (final row in rows)
                    MascotWithName(
                      color: row.member.color,
                      name: row.member.displayName,
                      caption: row.status.headline,
                      onTap: () => context.push(
                        row.member.isMe
                            ? Routes.statusPicker
                            : Routes.familyStatus,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PickCard extends ConsumerWidget {
  const _PickCard({required this.family});

  final Family family;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pick = ref.watch(todayPickProvider);

    return SoftPanel(
      margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      color: AppColors.primaryWeak,
      radius: AppSizes.radiusSheet,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      child: AsyncBody(
        value: pick,
        skeletonRows: 2,
        onRetry: () => ref.invalidate(todayPickProvider),
        builder: (pick) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 14,
          children: [
            // 왕관을 따로 한 줄에 두면 오른쪽이 비어 보여서(2026-11-05),
            // 질문 글과 한 줄에 두고 왕관은 오른쪽 위에 붙인다.
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 6,
                    children: [
                      Text(
                        pick.resultOpen
                            ? '오늘의 한 명 결과가 열렸어요'
                            : '오늘의 한 명, ${pick.totalCount}명 중 ${pick.pickedCount}명이 골랐어요',
                        style: AppText.captionStrong.copyWith(
                          color: AppColors.primaryPressed,
                        ),
                      ),
                      Text(pick.question, style: AppText.cardTitle),
                    ],
                  ),
                ),
                const FlatIcon(FlatIconAsset.pick, size: 52),
              ],
            ),
            if (pick.resultOpen)
              _ResultLink(pick: pick, family: family)
            else
              MemberStrip(
                children: [
                  for (final member in family.members)
                    MascotWithName(
                      color: member.color,
                      name: member.displayName,
                      size: AppSizes.mascotSm + 4,
                      onTap: () =>
                          context.push(Routes.dailyPick, extra: member.id),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _ResultLink extends StatelessWidget {
  const _ResultLink({required this.pick, required this.family});

  final DailyPick pick;
  final Family family;

  @override
  Widget build(BuildContext context) {
    final winner = family.memberById(pick.winnerId!);

    return SoftPanel(
      color: AppColors.white,
      padding: const EdgeInsets.all(12),
      onTap: () => context.push(Routes.dailyPickResult(pick.dateKey)),
      child: Row(
        spacing: 12,
        children: [
          Mascot(color: winner.color, size: AppSizes.mascotSm + 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  '${winner.displayName}, ${pick.winnerVotes}표',
                  style: AppText.headerTitle.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text('왜 골랐는지 한마디 ${pick.reasonCount}개', style: AppText.caption),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.grey400),
        ],
      ),
    );
  }
}

class _TodayEvents extends ConsumerWidget {
  const _TodayEvents({required this.family});

  final Family family;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final events = ref.watch(todayEventsProvider);

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        children: [
          SectionTitle(
            '오늘 가족 일정',
            trailing: TextLink(
              label: '캘린더',
              onPressed: () => context.go(Routes.calendar),
            ),
          ),
          AsyncBody(
            value: events,
            skeletonRows: 2,
            onRetry: () => ref.invalidate(todayEventsProvider),
            builder: (events) {
              if (events.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '오늘은 일정이 없어요',
                      style: AppText.row.copyWith(color: AppColors.grey500),
                    ),
                  ),
                );
              }
              return Column(
                children: [
                  for (final event in events)
                    EventRow(event: event, family: family, showOwner: false),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _TodayPhotos extends ConsumerWidget {
  const _TodayPhotos({required this.family});

  final Family family;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final picks = ref.watch(todayPicksProvider);

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        children: [
          SectionTitle(
            '오늘의 한 장',
            trailing: TextLink(
              label: '나도 올리기',
              bold: true,
              color: AppColors.primary,
              onPressed: () => context.push(Routes.photoUpload),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: AsyncBody(
              value: picks,
              skeletonRows: 1,
              onRetry: () => ref.invalidate(todayPicksProvider),
              builder: (picks) => GridView.count(
                crossAxisCount: 4,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 8,
                children: [
                  for (final pick in picks.take(3))
                    AlbumPhoto(
                      photo: pick.photo,
                      radius: AppSizes.radiusTile,
                      onTap: () =>
                          context.push(Routes.photoDetail(pick.photo.id)),
                    ),
                  Material(
                    color: AppColors.grey100,
                    borderRadius: BorderRadius.circular(AppSizes.radiusTile),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppSizes.radiusTile),
                      onTap: () => context.push(Routes.photoUpload),
                      child: const Icon(
                        Icons.add_rounded,
                        color: AppColors.grey500,
                        semanticLabel: '사진 올리기',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 로고 상단바의 왼쪽: 먼지 셋이 겹쳐 앉은 작은 표시와 앱 이름.
class _LogoMark extends StatelessWidget {
  const _LogoMark();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        const SizedBox(
          width: 44,
          height: 28,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                bottom: 0,
                child: Mascot(color: MascotColor.coral, size: 24),
              ),
              Positioned(
                left: 12,
                top: 0,
                child: Mascot(color: MascotColor.mint, size: 22),
              ),
              Positioned(
                left: 24,
                bottom: 0,
                child: Mascot(color: MascotColor.sky, size: 20),
              ),
            ],
          ),
        ),
        // 아주 큰 글씨에서 가족 칩, 알림과 겹치지 않게 줄어들 수 있게 한다.
        Flexible(
          child: Text(
            '오손도손',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.heading.copyWith(letterSpacing: -0.8),
          ),
        ),
      ],
    );
  }
}

/// 로고 상단바의 가족 이름 칩. 누르면 가족 바꾸기 시트.
class _FamilyChip extends StatelessWidget {
  const _FamilyChip({required this.name, required this.onTap});

  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.grey100,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 96),
                child: Text(
                  name,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.label,
                ),
              ),
              const Icon(
                Icons.expand_more_rounded,
                size: 18,
                color: AppColors.grey700,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
