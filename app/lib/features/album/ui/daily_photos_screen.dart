import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/data/async_combine.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/util/date_format.dart';
import '../../../core/widgets/widgets.dart';
import '../../family/family_providers.dart';
import '../album_providers.dart';
import 'album_photo.dart';

/// 4-14. 오늘의 한 장 모음. 한 달씩 넘겨 보고, 날마다 가족이 고른 사진이 한 줄로 나온다.
class DailyPhotosScreen extends ConsumerStatefulWidget {
  const DailyPhotosScreen({super.key});

  @override
  ConsumerState<DailyPhotosScreen> createState() => _DailyPhotosScreenState();
}

class _DailyPhotosScreenState extends ConsumerState<DailyPhotosScreen> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  bool get _isThisMonth {
    final now = DateTime.now();
    return _month.year == now.year && _month.month == now.month;
  }

  void _shift(int months) {
    setState(() => _month = DateTime(_month.year, _month.month + months));
  }

  @override
  Widget build(BuildContext context) {
    final data = combineAsync(
      ref.watch(dailyMonthProvider(_month)),
      ref.watch(currentFamilyProvider),
    );

    return Scaffold(
      appBar: const AppHeader(title: '오늘의 한 장 모음'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                IconButton(
                  tooltip: '지난달',
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: () => _shift(-1),
                ),
                Expanded(
                  child: Text(
                    '${_month.year}년 ${_month.month}월',
                    textAlign: TextAlign.center,
                    style: AppText.rowTitle,
                  ),
                ),
                IconButton(
                  tooltip: '다음 달',
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: _isThisMonth ? null : () => _shift(1),
                ),
              ],
            ),
          ),
          Expanded(
            child: AsyncBody(
              value: data,
              onRetry: () => ref.invalidate(dailyMonthProvider(_month)),
              builder: (data) {
                final (days, family) = data;
                if (days.isEmpty) {
                  // 이번 달이면 바로 오늘의 한 장을 올리러 가게 한다. 지난달은 이제 올릴 수 없어 버튼이 없다.
                  return EmptyState(
                    icon: FlatIconAsset.album,
                    message: '이 달에는 고른 사진이 없어요',
                    actionLabel: _isThisMonth ? '오늘의 한 장 올리기' : null,
                    onAction: () => context.push(Routes.photoUpload),
                  );
                }
                return ListView(
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    for (final day in days) ...[
                      SectionTitle(
                        KDate.monthDayWeekday(day.date),
                        small: true,
                      ),
                      SizedBox(
                        height: 128,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          children: [
                            for (final pick in day.picks)
                              Padding(
                                padding: const EdgeInsets.only(right: 10),
                                child: SizedBox(
                                  width: 96,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    spacing: 6,
                                    children: [
                                      AlbumPhoto(
                                        photo: pick.photo,
                                        radius: AppSizes.radiusTile,
                                        onTap: () => context.push(
                                          Routes.photoDetail(pick.photo.id),
                                        ),
                                      ),
                                      Text(
                                        family
                                            .memberById(pick.memberId)
                                            .displayName,
                                        style: AppText.caption,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
