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
import '../anniversary_providers.dart';
import '../data/anniversary_models.dart';
import 'wish_add_screen.dart';

/// 3-10. 위시리스트. 구성원별로 각자 올린 목록만 본다(누가 준비하는지는 없다).
class WishlistScreen extends ConsumerStatefulWidget {
  const WishlistScreen({super.key, this.initialMemberId});

  final String? initialMemberId;

  @override
  ConsumerState<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends ConsumerState<WishlistScreen> {
  late String? _memberId = widget.initialMemberId;

  @override
  Widget build(BuildContext context) {
    final data = combineAsync(
      ref.watch(currentFamilyProvider),
      combineAsync(
        ref.watch(wishCountsProvider),
        ref.watch(upcomingAnniversariesProvider),
      ),
    );

    return Scaffold(
      appBar: const AppHeader(title: '위시리스트'),
      body: AsyncBody(
        value: data,
        onRetry: () => ref.invalidate(wishCountsProvider),
        builder: (data) {
          final (family, (counts, anniversaries)) = data;
          final selected = family.memberById(
            _memberId ?? family.others.first.id,
          );
          final birthday = anniversaries
              .where((a) => a.wishOwnerId == selected.id)
              .firstOrNull;

          return Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: Row(
                  spacing: 8,
                  children: [
                    for (final member in family.members)
                      SelectChip(
                        label:
                            '${member.displayName} ${counts[member.id] ?? 0}',
                        selected: member.id == selected.id,
                        onTap: () => setState(() => _memberId = member.id),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: _WishList(member: selected, birthday: birthday),
              ),
              BottomActionBar(
                children: [
                  PillButton(
                    label: '내 위시리스트 올리기',
                    tone: ButtonTone.neutral,
                    onPressed: () => context.push(Routes.wishAdd),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _WishList extends ConsumerWidget {
  const _WishList({required this.member, required this.birthday});

  final Member member;
  final Anniversary? birthday;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wishes = ref.watch(wishesOfProvider(member.id));
    final heading = member.isMe
        ? '내가 갖고 싶은 것'
        : '${withJosa(member.displayName, Josa.iGa)} 갖고 싶은 것';

    return AsyncBody(
      value: wishes,
      onRetry: () => ref.invalidate(wishesOfProvider(member.id)),
      builder: (wishes) => ListView(
        children: [
          SectionTitle(
            heading,
            trailing: birthday == null
                ? null
                : Text(
                    '${birthday!.kind.label} ${KDate.dDay(birthday!.nextDate, DateTime.now())}',
                    style: AppText.captionStrong.copyWith(
                      color: AppColors.dangerInk,
                    ),
                  ),
          ),
          if (wishes.isEmpty)
            EmptyState(
              icon: FlatIconAsset.gift,
              message: '아직 올린 게 없어요',
              compact: true,
              // 내 목록일 때만 올리기 버튼. 다른 사람 목록은 그 사람이 올려야 한다.
              actionLabel: member.isMe ? '위시 올리기' : null,
              onAction: member.isMe ? () => context.push(Routes.wishAdd) : null,
            ),
          for (final wish in wishes)
            InkWell(
              onTap: () => context.push(Routes.wishDetail(wish.id)),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                child: Row(
                  spacing: 14,
                  children: [
                    SizedBox(
                      width: 56,
                      child: PhotoTile(
                        colorSeed: wish.colorSeed,
                        image: wishImage(wish.photoPath),
                        radius: AppSizes.radiusTile,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 2,
                        children: [
                          Text(wish.title, style: AppText.bodyStrong),
                          Text(
                            [
                              if (wish.price != null) formatWon(wish.price!),
                              ?wish.note?.split('.').first,
                            ].join(', '),
                            style: AppText.caption,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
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
