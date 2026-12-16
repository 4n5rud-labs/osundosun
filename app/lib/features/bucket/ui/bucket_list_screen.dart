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
import '../bucket_providers.dart';
import '../data/bucket_models.dart';

/// 4-10. 우리 가족 버킷리스트.
class BucketListScreen extends ConsumerWidget {
  const BucketListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = combineAsync(
      ref.watch(bucketItemsProvider),
      ref.watch(currentFamilyProvider),
    );

    return Scaffold(
      appBar: AppHeader(
        title: '우리 가족 버킷리스트',
        actions: [
          IconButton(
            tooltip: '추가하기',
            icon: const Icon(Icons.add_rounded, size: 28),
            onPressed: () => context.push(Routes.bucketAdd),
          ),
        ],
      ),
      body: AsyncBody(
        value: data,
        onRetry: () => ref.invalidate(bucketItemsProvider),
        builder: (data) {
          final (items, family) = data;
          final todo = items.where((item) => !item.done).toList();
          final done = items.where((item) => item.done).toList()
            ..sort((a, b) => b.doneAt!.compareTo(a.doneAt!));

          if (items.isEmpty) {
            return EmptyState(
              icon: FlatIconAsset.bucket,
              message: '가족과 같이 해 보고 싶은 게 있나요?',
              actionLabel: '버킷 담기',
              onAction: () => context.push(Routes.bucketAdd),
            );
          }

          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              SoftPanel(
                margin: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                color: AppColors.primaryWeak,
                radius: AppSizes.radiusPanel,
                padding: const EdgeInsets.all(18),
                child: Row(
                  spacing: 14,
                  children: [
                    const FlatIcon(FlatIconAsset.bucket, size: 52),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 8,
                        children: [
                          Text(
                            '같이 하고 싶은 것 ${items.length}개 중 ${done.length}개 해냈어요',
                            style: AppText.rowTitle,
                          ),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: items.isEmpty
                                  ? 0
                                  : done.length / items.length,
                              minHeight: 8,
                              color: AppColors.primary,
                              backgroundColor: AppColors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SectionTitle('하고 싶어요 ${todo.length}'),
              for (final item in todo) _TodoRow(item: item, family: family),
              const SizedBox(height: 8),
              SectionTitle('해냈어요 ${done.length}'),
              SizedBox(
                // 사진 128 + 제목과 날짜 두 줄.
                height: 142 + MediaQuery.textScalerOf(context).scale(40),
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    for (final item in done)
                      Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: SizedBox(
                          width: 128,
                          child: GestureDetector(
                            onTap: () =>
                                context.push(Routes.bucketDetail(item.id)),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 6,
                              children: [
                                PhotoTile(
                                  colorSeed:
                                      item.donePhotoSeeds.firstOrNull ?? 0,
                                  image: item.donePhotoImage(0),
                                  radius: AppSizes.radiusTile,
                                ),
                                Text(
                                  item.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.label.copyWith(
                                    color: AppColors.grey900,
                                  ),
                                ),
                                Text(
                                  '${item.doneAt!.year}.${item.doneAt!.month.toString().padLeft(2, '0')}',
                                  style: AppText.small,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TodoRow extends StatelessWidget {
  const _TodoRow({required this.item, required this.family});

  final BucketItem item;
  final Family family;

  @override
  Widget build(BuildContext context) {
    final proposer = family.memberById(item.proposerId);
    final proposerText = proposer.isMe
        ? '내가 제안'
        : '${withJosa(proposer.displayName, Josa.iGa)} 제안';

    return InkWell(
      onTap: () => context.push(Routes.bucketDetail(item.id)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(item.title, style: AppText.bodyStrong),
                  Text(
                    '${item.whenLabel}, $proposerText',
                    style: AppText.caption,
                  ),
                ],
              ),
            ),
            Semantics(
              label: '나도 ${item.meTooIds.length}명',
              excludeSemantics: true,
              child: Container(
                height: 30,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: const ShapeDecoration(
                  color: AppColors.heartWeak,
                  shape: StadiumBorder(),
                ),
                child: Row(
                  spacing: 4,
                  children: [
                    const Icon(
                      Icons.favorite_rounded,
                      size: 14,
                      color: AppColors.heart,
                    ),
                    Text(
                      '${item.meTooIds.length}',
                      style: AppText.captionStrong.copyWith(
                        color: AppColors.dangerInk,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 4-11. 버킷 상세: 나도, 투표로 정하기, 한마디, 해냈어요.
class BucketDetailScreen extends ConsumerWidget {
  const BucketDetailScreen({super.key, required this.itemId});

  final String itemId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = combineAsync(
      ref.watch(bucketItemProvider(itemId)),
      ref.watch(currentFamilyProvider),
    );

    final mine = data.value?.$1.proposerId == data.value?.$2.me.id;

    return Scaffold(
      appBar: AppHeader(
        actions: [
          if (mine && data.hasValue)
            TextLink(
              label: '고치기',
              bold: true,
              onPressed: () => context.push(Routes.bucketEdit(itemId)),
            ),
        ],
      ),
      body: AsyncBody(
        value: data,
        onRetry: () => ref.invalidate(bucketItemProvider(itemId)),
        builder: (data) {
          final (item, family) = data;
          final proposer = family.memberById(item.proposerId);
          final iMeToo = item.meTooIds.contains(family.me.id);
          final meTooNames = item.meTooIds
              .map((id) => family.memberById(id).displayName)
              .join(', ');

          Future<void> toggle() async {
            await ref.read(bucketRepositoryProvider).toggleMeToo(item.id);
            invalidateBucket(ref);
          }

          Future<void> sendComment(String text) async {
            await ref.read(bucketRepositoryProvider).addComment(item.id, text);
            invalidateBucket(ref);
          }

          Future<void> deleteComment(BucketComment comment) async {
            final ok = await showConfirmDialog(
              context,
              title: '한마디를 지울까요?',
              message: '가족 모두에게서 사라져요.',
              confirmLabel: '지우기',
            );
            if (!ok) {
              return;
            }
            await ref
                .read(bucketRepositoryProvider)
                .deleteComment(item.id, comment.id);
            invalidateBucket(ref);
          }

          return Column(
            children: [
              Expanded(
                child: ListView(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 6,
                        children: [
                          Text(
                            item.done ? '해냈어요' : '하고 싶어요',
                            style: AppText.captionStrong.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
                          Text(item.title, style: AppText.title),
                          Text(
                            '${proposer.isMe ? '내가' : withJosa(proposer.displayName, Josa.iGa)} '
                            '${KDate.monthDay(item.proposedAt)}에 제안했어요. '
                            '${item.whenLabel}쯤 하고 싶어요.',
                            style: AppText.row.copyWith(
                              color: AppColors.grey700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (item.done)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Row(
                          spacing: 6,
                          children: [
                            for (final (index, seed)
                                in item.donePhotoSeeds.indexed)
                              Expanded(
                                child: PhotoTile(
                                  colorSeed: seed,
                                  image: item.donePhotoImage(index),
                                  radius: AppSizes.radiusTile,
                                ),
                              ),
                          ],
                        ),
                      )
                    else ...[
                      SoftPanel(
                        margin: const EdgeInsets.symmetric(horizontal: 20),
                        color: AppColors.heartWeak,
                        child: Row(
                          spacing: 12,
                          children: [
                            Expanded(
                              child: Text(
                                '$meTooNames, ${item.meTooIds.length}명이 "나도"를 눌렀어요',
                                style: AppText.label.copyWith(
                                  color: AppColors.grey900,
                                ),
                              ),
                            ),
                            SelectChip(
                              label: iMeToo ? '나도 했어요' : '나도',
                              leading: Icon(
                                iMeToo
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                size: 16,
                                color: AppColors.heart,
                              ),
                              selected: false,
                              onTap: toggle,
                            ),
                          ],
                        ),
                      ),
                      NavRow(
                        title: '가족 투표로 정하기',
                        subtitle: '언제 할지 가족에게 물어봐요',
                        leading: const FlatIcon(FlatIconAsset.vote),
                        onTap: () => context.push(
                          Routes.pollCreate,
                          extra: '${item.title}, 언제 할까?',
                        ),
                      ),
                    ],
                    const SectionBand(),
                    const SizedBox(height: 8),
                    SectionTitle('한마디 ${item.comments.length}', small: true),
                    for (final comment in item.comments)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 8,
                        ),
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
                                    family
                                        .memberById(comment.authorId)
                                        .displayName,
                                    style: AppText.captionStrong,
                                  ),
                                  Text(comment.text, style: AppText.row),
                                ],
                              ),
                            ),
                            if (comment.authorId == family.me.id)
                              TextLink(
                                label: '지우기',
                                onPressed: () => deleteComment(comment),
                              ),
                          ],
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                      child: CommentComposer(
                        hint: '한마디 남기기',
                        onSend: sendComment,
                      ),
                    ),
                    if (item.doneNote != null)
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(item.doneNote!, style: AppText.body),
                      ),
                  ],
                ),
              ),
              if (!item.done)
                BottomActionBar(
                  horizontalPadding: 20,
                  children: [
                    PillButton(
                      label: '해냈어요',
                      onPressed: () => context.push(Routes.bucketDone(item.id)),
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
