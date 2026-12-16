import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/data/async_combine.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/util/date_format.dart';
import '../../../core/util/number_format.dart';
import '../../../core/widgets/widgets.dart';
import '../../family/data/family_models.dart';
import '../../family/family_providers.dart';
import '../album_providers.dart';
import '../data/album_models.dart';
import 'album_photo.dart';

enum AlbumView {
  folders('폴더'),
  date('날짜'),
  year('연도');

  const AlbumView(this.label);

  final String label;
}

/// 4-1, 4-2, 4-3. 앨범 탭: 폴더, 날짜, 연도로 바꿔 본다.
class AlbumScreen extends ConsumerStatefulWidget {
  const AlbumScreen({super.key});

  @override
  ConsumerState<AlbumScreen> createState() => _AlbumScreenState();
}

class _AlbumScreenState extends ConsumerState<AlbumScreen> {
  AlbumView _view = AlbumView.folders;

  @override
  Widget build(BuildContext context) {
    final count = ref.watch(albumCountProvider).value;

    return Scaffold(
      appBar: TabHeader(
        title: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          spacing: 8,
          children: [
            const Text('앨범'),
            if (count != null)
              Text(
                withComma(count),
                style: AppText.rowTitle.copyWith(color: AppColors.primary),
              ),
          ],
        ),
        // 사진 올리기는 하단 바 가운데 카메라 버튼이 맡는다.
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
            child: Segmented<AlbumView>(
              options: AlbumView.values,
              selected: _view,
              labelOf: (view) => view.label,
              onChanged: (view) => setState(() => _view = view),
            ),
          ),
          Expanded(
            child: switch (_view) {
              AlbumView.folders => const _FoldersView(),
              AlbumView.date => const _DateView(),
              AlbumView.year => _YearView(
                onOpenYear: () => setState(() => _view = AlbumView.date),
              ),
            },
          ),
        ],
      ),
    );
  }
}

class _FoldersView extends ConsumerWidget {
  const _FoldersView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = combineAsync(
      combineAsync(ref.watch(todayPicksProvider), ref.watch(foldersProvider)),
      ref.watch(currentFamilyProvider),
    );

    return AsyncBody(
      value: data,
      onRetry: () => invalidateAlbum(ref),
      builder: (data) {
        final ((picks, folders), family) = data;
        final iPicked = picks.any((p) => p.memberId == family.me.id);

        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            SectionTitle(
              '오늘의 한 장',
              small: true,
              trailing: TextLink(
                label: '모아 보기',
                bold: true,
                color: AppColors.grey700,
                onPressed: () => context.push(Routes.dailyPhotos),
              ),
            ),
            SizedBox(
              height: 92,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  for (final pick in picks)
                    _StoryRing(
                      label: family.memberById(pick.memberId).displayName,
                      photo: pick.photo,
                      onTap: () =>
                          context.push(Routes.photoDetail(pick.photo.id)),
                    ),
                  if (!iPicked)
                    _AddRing(onTap: () => context.push(Routes.photoUpload)),
                ],
              ),
            ),
            const SizedBox(height: 8),
            SectionTitle(
              '폴더 ${folders.length}',
              small: true,
              trailing: TextLink(
                label: '새 폴더',
                leading: Icons.add_rounded,
                bold: true,
                color: AppColors.grey700,
                onPressed: () => context.push(Routes.folderNew),
              ),
            ),
            if (folders.isEmpty)
              EmptyState(
                icon: FlatIconAsset.album,
                message: '아직 만든 폴더가 없어요',
                actionLabel: '폴더 만들기',
                onAction: () => context.push(Routes.folderNew),
                compact: true,
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 16,
                  childAspectRatio: 0.78,
                  children: [
                    for (final folder in folders) FolderCard(folder: folder),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// 폴더 표지: 큰 칸 하나와 작은 칸 둘.
class FolderCard extends StatelessWidget {
  const FolderCard({super.key, required this.folder});

  final Folder folder;

  @override
  Widget build(BuildContext context) {
    Widget cover(int index) {
      if (index < folder.covers.length) {
        return AlbumPhoto(
          photo: folder.covers[index],
          radius: 0,
          aspectRatio: null,
        );
      }
      return const ColoredBox(color: AppColors.grey100);
    }

    return Semantics(
      button: true,
      label: '${folder.name}, ${folder.photoCount}장',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => context.push(Routes.folderDetail(folder.id)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Row(
                  spacing: 2,
                  children: [
                    Expanded(flex: 2, child: cover(0)),
                    Expanded(
                      child: Column(
                        spacing: 2,
                        children: [
                          Expanded(child: cover(1)),
                          Expanded(child: cover(2)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 1,
              children: [
                Text(
                  folder.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.rowTitle,
                ),
                Text('${folder.photoCount}장', style: AppText.caption),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StoryRing extends StatelessWidget {
  const _StoryRing({
    required this.label,
    required this.photo,
    required this.onTap,
  });

  final String label;
  final Photo photo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          spacing: 6,
          children: [
            Container(
              width: 64,
              height: 64,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primary, width: 2),
              ),
              child: ClipOval(child: AlbumPhoto(photo: photo, radius: 0)),
            ),
            Text(
              label,
              style: AppText.small.copyWith(color: AppColors.grey700),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddRing extends StatelessWidget {
  const _AddRing({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '내 오늘의 한 장 올리기',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          spacing: 6,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: AppColors.grey100,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.add_rounded, color: AppColors.grey500),
            ),
            Text('나', style: AppText.small.copyWith(color: AppColors.grey500)),
          ],
        ),
      ),
    );
  }
}

class _DateView extends ConsumerWidget {
  const _DateView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = combineAsync(
      ref.watch(byDateProvider),
      ref.watch(currentFamilyProvider),
    );

    return AsyncBody(
      value: data,
      onRetry: () => ref.invalidate(byDateProvider),
      builder: (data) {
        final (feed, family) = data;
        final groups = feed.groups;
        if (groups.isEmpty) {
          return const _NoPhotos();
        }
        final now = DateTime.now();
        // 끝에서 몇 날 앞까지 내려오면 다음 쪽을 미리 받는다. 맨 끝에 닿아 멈춘 듯 보이지 않게.
        return NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            if (feed.hasMore && notification.metrics.extentAfter < 800) {
              ref.read(byDateProvider.notifier).loadMore();
            }
            return false;
          },
          child: ListView.builder(
            padding: const EdgeInsets.only(bottom: 24),
            itemCount: groups.length + (feed.hasMore ? 1 : 0),
            itemBuilder: (context, index) {
              if (index == groups.length) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: SizedBox.square(
                      dimension: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                );
              }
              final group = groups[index];
              final relative = KDate.relativeDay(group.date, now);
              final title = relative == '오늘' || relative == '어제'
                  ? '$relative, ${KDate.monthDayWeekday(group.date)}'
                  : KDate.monthDayWeekday(group.date);
              return _DaySection(
                title: group.date.year == now.year
                    ? title
                    : '${group.date.year}년 $title',
                who: _uploaders(group.photos, family),
                photos: group.photos,
              );
            },
          ),
        );
      },
    );
  }

  static String _uploaders(List<Photo> photos, Family family) {
    return photos
        .map((p) => p.uploaderId)
        .toSet()
        .map((id) => family.memberById(id).displayName)
        .join(', ');
  }
}

class _DaySection extends StatelessWidget {
  const _DaySection({
    required this.title,
    required this.who,
    required this.photos,
  });

  final String title;
  final String who;
  final List<Photo> photos;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: AppText.rowTitle)),
              Text(who, style: AppText.caption),
            ],
          ),
          PhotoGrid(photos: photos),
        ],
      ),
    );
  }
}

/// 네 칸 사진 격자 (간격 3). 날짜별, 폴더 상세가 같이 쓴다.
class PhotoGrid extends StatelessWidget {
  const PhotoGrid({
    super.key,
    required this.photos,
    this.selectedIds,
    this.onTap,
  });

  final List<Photo> photos;

  /// null이 아니면 고르기 모드.
  final Set<String>? selectedIds;
  final ValueChanged<Photo>? onTap;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 4,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 3,
      crossAxisSpacing: 3,
      children: [
        for (final photo in photos)
          AlbumPhoto(
            photo: photo,
            selected: selectedIds?.contains(photo.id),
            onTap: () => onTap == null
                ? context.push(Routes.photoDetail(photo.id))
                : onTap!(photo),
          ),
      ],
    );
  }
}

class _YearView extends ConsumerWidget {
  const _YearView({required this.onOpenYear});

  final VoidCallback onOpenYear;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = combineAsync(
      ref.watch(byYearProvider),
      ref.watch(memoryProvider),
    );

    return AsyncBody(
      value: data,
      onRetry: () => ref.invalidate(byYearProvider),
      builder: (data) {
        final (years, memory) = data;
        if (years.isEmpty) {
          return const _NoPhotos();
        }
        return ListView(
          padding: const EdgeInsets.only(top: 12, bottom: 24),
          children: [
            if (memory != null)
              SoftPanel(
                margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                color: AppColors.heartWeak,
                padding: const EdgeInsets.all(12),
                onTap: () =>
                    context.push(Routes.photoDetail(memory.photos.first.id)),
                child: Row(
                  spacing: 14,
                  children: [
                    SizedBox(
                      width: 64,
                      child: AlbumPhoto(
                        photo: memory.photos.first,
                        radius: AppSizes.radiusTile,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 2,
                        children: [
                          const Text('1년 전 오늘', style: AppText.bodyStrong),
                          Text(
                            '${KDate.full(memory.date)}, 사진 ${memory.photos.length}장',
                            style: AppText.caption,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            for (final year in years)
              InkWell(
                onTap: onOpenYear,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  child: Row(
                    spacing: 14,
                    children: [
                      SizedBox(
                        width: 156,
                        child: Row(
                          spacing: 2,
                          children: [
                            for (final photo in year.covers)
                              Expanded(child: AlbumPhoto(photo: photo)),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 2,
                          children: [
                            Text('${year.year}', style: AppText.cardTitle),
                            Text(
                              [
                                '${withComma(year.count)}장',
                                ?year.note,
                              ].join(', '),
                              style: AppText.caption,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// 날짜와 연도 보기에서 사진이 한 장도 없을 때. 두 보기가 같은 문구를 쓴다.
class _NoPhotos extends StatelessWidget {
  const _NoPhotos();

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: FlatIconAsset.album,
      message: '첫 사진을 올려볼까요?',
      actionLabel: '사진 올리기',
      onAction: () => context.push(Routes.photoUpload),
    );
  }
}
