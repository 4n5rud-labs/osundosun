import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/data/async_combine.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/util/date_format.dart';
import '../../../core/util/korean.dart';
import '../../../core/widgets/widgets.dart';
import '../../family/family_providers.dart';
import '../anniversary_providers.dart';
import '../data/anniversary_models.dart';
import 'wish_add_screen.dart';

/// 3-11. 위시 상세.
class WishDetailScreen extends ConsumerWidget {
  const WishDetailScreen({super.key, required this.wishId});

  final String wishId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = combineAsync(
      ref.watch(wishProvider(wishId)),
      combineAsync(
        ref.watch(currentFamilyProvider),
        ref.watch(upcomingAnniversariesProvider),
      ),
    );

    final mine =
        data.value?.$2.$1.memberById(data.value!.$1.ownerId).isMe ?? false;

    return Scaffold(
      appBar: AppHeader(
        actions: [
          if (mine)
            TextLink(
              label: '고치기',
              bold: true,
              onPressed: () => context.push(Routes.wishEdit(wishId)),
            ),
        ],
      ),
      body: AsyncBody(
        value: data,
        onRetry: () => ref.invalidate(wishProvider(wishId)),
        builder: (data) {
          final (wish, (family, anniversaries)) = data;
          final owner = family.memberById(wish.ownerId);
          final birthday = anniversaries
              .where((a) => a.wishOwnerId == wish.ownerId)
              .firstOrNull;

          return Column(
            children: [
              Expanded(
                child: ListView(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: PhotoTile(
                        colorSeed: wish.colorSeed,
                        image: wishImage(wish.photoPath),
                        radius: 20,
                        aspectRatio: 4 / 3,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 6,
                        children: [
                          Row(
                            spacing: 6,
                            children: [
                              Mascot(color: owner.color, size: 22),
                              Text(
                                owner.isMe
                                    ? '내가 올렸어요'
                                    : '${withJosa(owner.displayName, Josa.iGa)} 올렸어요',
                                style: AppText.captionStrong,
                              ),
                            ],
                          ),
                          Text(wish.title, style: AppText.title),
                          if (wish.price != null)
                            Text(
                              formatWon(wish.price!),
                              style: AppText.cardTitle.copyWith(
                                color: AppColors.primary,
                              ),
                            ),
                          if (wish.note != null) ...[
                            const SizedBox(height: 8),
                            Text(wish.note!, style: AppText.body),
                          ],
                        ],
                      ),
                    ),
                    const SectionBand(),
                    if (birthday != null)
                      NavRow(
                        title: birthday.kind.label,
                        value: KDate.monthDayWeekday(birthday.nextDate),
                        onTap: () => context.push(Routes.anniversaries),
                      ),
                    NavRow(
                      title: '올린 날',
                      value: KDate.monthDay(wish.createdAt),
                      showChevron: false,
                    ),
                  ],
                ),
              ),
              if (wish.link != null)
                BottomActionBar(
                  horizontalPadding: 20,
                  children: [
                    PillButton(
                      label: '쇼핑몰에서 보기',
                      onPressed: () async {
                        final opened = await launchUrl(
                          Uri.parse(wish.link!),
                          mode: LaunchMode.externalApplication,
                        );
                        if (!opened && context.mounted) {
                          showNoticeToast(context, '쇼핑몰 주소를 열지 못했어요');
                        }
                      },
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
