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
import '../anniversary_providers.dart';
import '../data/anniversary_models.dart';

/// 3-8. 기념일 D-day. 가장 가까운 날을 위에 크게, 위시리스트로 이어진다.
class AnniversariesScreen extends ConsumerWidget {
  const AnniversariesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = combineAsync(
      ref.watch(upcomingAnniversariesProvider),
      combineAsync(
        ref.watch(anniversarySettingsProvider),
        ref.watch(wishCountsProvider),
      ),
    );

    return Scaffold(
      appBar: AppHeader(
        title: '기념일',
        actions: [
          IconButton(
            tooltip: '기념일 추가',
            icon: const Icon(Icons.add_rounded, size: 28),
            onPressed: () => context.push(Routes.anniversaryAdd),
          ),
        ],
      ),
      body: AsyncBody(
        value: data,
        onRetry: () => ref.invalidate(upcomingAnniversariesProvider),
        builder: (data) {
          final (items, (settings, wishCounts)) = data;
          final now = DateTime.now();
          final next = items.firstOrNull;
          final rest = items.skip(1).toList();

          Future<void> save(AnniversarySettings value) async {
            await ref.read(anniversaryRepositoryProvider).saveSettings(value);
            ref.invalidate(anniversarySettingsProvider);
          }

          void openWish(Anniversary a) {
            context.push(Routes.wishlist, extra: a.wishOwnerId);
          }

          void openEdit(Anniversary a) {
            context.push(Routes.anniversaryEdit(a.id));
          }

          return ListView(
            children: [
              if (next != null)
                SoftPanel(
                  margin: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                  color: AppColors.heartWeak,
                  radius: AppSizes.radiusPanel,
                  padding: const EdgeInsets.all(20),
                  onTap: next.wishOwnerId == null
                      ? () => openEdit(next)
                      : () => openWish(next),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 4,
                          children: [
                            Text(
                              KDate.monthDayWeekday(next.nextDate),
                              style: AppText.captionStrong.copyWith(
                                color: AppColors.dangerInk,
                              ),
                            ),
                            Text(
                              '${next.title} ${KDate.dDay(next.nextDate, now)}',
                              style: AppText.title,
                            ),
                            if (next.wishOwnerId != null)
                              Text(
                                '위시리스트 ${wishCounts[next.wishOwnerId] ?? 0}개',
                                style: AppText.label,
                              ),
                            if (next.wishOwnerId != null)
                              TextLink(
                                label: '기념일 고치기',
                                onPressed: () => openEdit(next),
                              ),
                          ],
                        ),
                      ),
                      const FlatIcon(FlatIconAsset.gift, size: 64),
                    ],
                  ),
                ),
              if (items.isEmpty)
                EmptyState(
                  icon: FlatIconAsset.gift,
                  message: '챙길 기념일을 넣어 볼까요?',
                  actionLabel: '기념일 추가',
                  onAction: () => context.push(Routes.anniversaryAdd),
                  compact: true,
                ),
              if (rest.isNotEmpty) const SectionTitle('다가오는 날'),
              for (final a in rest)
                NavRow(
                  title: a.title,
                  subtitle: _subtitle(a),
                  trailing: Text(
                    KDate.dDay(a.nextDate, now),
                    style: AppText.rowTitle.copyWith(color: AppColors.grey700),
                  ),
                  onTap: () => openEdit(a),
                ),
              const SectionBand(),
              SwitchRow(
                title: '일주일 전에 알려주기',
                subtitle: '생신과 기념일은 하루 전에 한 번 더 알려줘요',
                value: settings.remindWeekBefore,
                onChanged: (v) => save(
                  AnniversarySettings(
                    remindWeekBefore: v,
                    autoLunar: settings.autoLunar,
                  ),
                ),
              ),
              SwitchRow(
                title: '음력 날짜 자동 계산',
                subtitle: '해마다 양력 날짜를 바꿔 알려줘요',
                value: settings.autoLunar,
                onChanged: (v) => save(
                  AnniversarySettings(
                    remindWeekBefore: settings.remindWeekBefore,
                    autoLunar: v,
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }

  static String _subtitle(Anniversary a) {
    final date = '${a.month}월 ${a.day}일';
    final years = a.yearsAt(a.nextDate);
    if (a.lunar) {
      return '음력 $date, 올해는 양력 ${KDate.monthDay(a.nextDate)}';
    }
    if (years != null) {
      return '$date, $years주년';
    }
    return date;
  }
}
