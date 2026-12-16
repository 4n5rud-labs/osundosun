import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/util/date_format.dart';
import '../../../core/widgets/widgets.dart';
import '../../anniversary/anniversary_providers.dart';
import '../../family/family_providers.dart';
import '../../home/ui/family_switch_sheet.dart';
import '../../notifications/notification_providers.dart';

/// 5-1. 전체 탭: 나, "우리 가족" 여섯 칸, 설정.
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final family = ref.watch(currentFamilyProvider).value;
    final hasUnread = ref.watch(hasUnreadProvider).value ?? false;
    final nextAnniversary = ref
        .watch(upcomingAnniversariesProvider)
        .value
        ?.firstOrNull;
    final dDay = nextAnniversary == null
        ? null
        : KDate.dDay(nextAnniversary.nextDate, DateTime.now());

    final tiles = [
      (FlatIconAsset.status, '지금\n우리 가족', Routes.familyStatus, null),
      (FlatIconAsset.bucket, '버킷리스트', Routes.bucketList, null),
      (FlatIconAsset.gift, '기념일과\n선물', Routes.anniversaries, dDay),
      (FlatIconAsset.memo, '가족 메모', Routes.memoBoard, null),
      (FlatIconAsset.steps, '함께 걷기', Routes.steps, null),
      (FlatIconAsset.vote, '가족 투표', Routes.pollList, null),
    ];

    return Scaffold(
      appBar: TabHeader(
        title: const Text('전체'),
        actions: [
          BellButton(
            hasNew: hasUnread,
            onPressed: () => context.push(Routes.notifications),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          if (family != null)
            SoftPanel(
              margin: const EdgeInsets.fromLTRB(20, 4, 20, 0),
              onTap: () => showFamilySwitchSheet(context),
              child: Row(
                spacing: 14,
                children: [
                  Mascot(color: family.me.color, size: AppSizes.mascotMd),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        Text(
                          '${family.me.realName} (나)',
                          style: AppText.bodyStrong,
                        ),
                        Text(family.name, style: AppText.caption),
                      ],
                    ),
                  ),
                  Text(
                    '가족 바꾸기',
                    style: AppText.label.copyWith(color: AppColors.grey600),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          const SectionTitle('우리 가족'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: GridView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                // 아이콘 52 + 이름 두 줄. 글씨가 커지면 칸도 같이 커진다.
                mainAxisExtent: 88 + MediaQuery.textScalerOf(context).scale(44),
              ),
              children: [
                for (final (icon, label, route, badge) in tiles)
                  _GridTile(
                    icon: icon,
                    label: label,
                    badge: badge,
                    onTap: () => context.push(route),
                  ),
              ],
            ),
          ),
          const SectionBand(margin: EdgeInsets.only(top: 20)),
          const SizedBox(height: 8),
          const SectionTitle('설정'),
          NavRow(
            title: '가족 설정',
            subtitle: '구성원, 초대, 폰 상태, 알림',
            onTap: () => context.push(Routes.settings),
          ),
        ],
      ),
    );
  }
}

class _GridTile extends StatelessWidget {
  const _GridTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badge,
  });

  final FlatIconAsset icon;
  final String label;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: [label.replaceAll('\n', ' '), ?badge].join(', '),
      excludeSemantics: true,
      child: Material(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(AppSizes.radiusPanel),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 8,
              children: [
                FlatIcon(icon, size: 52),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4,
                  children: [
                    Flexible(
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        style: AppText.label.copyWith(color: AppColors.grey900),
                      ),
                    ),
                    if (badge != null)
                      Text(
                        badge!,
                        style: AppText.small.copyWith(
                          color: AppColors.heart,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
