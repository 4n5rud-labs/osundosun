import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/async_combine.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/util/date_format.dart';
import '../../../core/widgets/widgets.dart';
import '../../family/family_providers.dart';
import '../album_providers.dart';
import '../data/album_models.dart';
import 'album_photo.dart';

/// 4-7. 사진 댓글.
class PhotoCommentsScreen extends ConsumerStatefulWidget {
  const PhotoCommentsScreen({super.key, required this.photoId});

  final String photoId;

  @override
  ConsumerState<PhotoCommentsScreen> createState() =>
      _PhotoCommentsScreenState();
}

class _PhotoCommentsScreenState extends ConsumerState<PhotoCommentsScreen> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _text.text.trim();
    if (text.isEmpty) {
      return;
    }
    _text.clear();
    await ref.read(albumRepositoryProvider).addComment(widget.photoId, text);
    ref
      ..invalidate(photoCommentsProvider(widget.photoId))
      ..invalidate(photoProvider(widget.photoId));
  }

  Future<void> _deleteComment(PhotoComment comment) async {
    final ok = await showConfirmDialog(
      context,
      title: '댓글을 지울까요?',
      message: '가족 모두에게서 사라져요.',
      confirmLabel: '지우기',
    );
    if (!ok) {
      return;
    }
    await ref
        .read(albumRepositoryProvider)
        .deleteComment(widget.photoId, comment.id);
    ref
      ..invalidate(photoCommentsProvider(widget.photoId))
      ..invalidate(photoProvider(widget.photoId));
  }

  @override
  Widget build(BuildContext context) {
    final data = combineAsync(
      combineAsync(
        ref.watch(photoProvider(widget.photoId)),
        ref.watch(photoCommentsProvider(widget.photoId)),
      ),
      ref.watch(currentFamilyProvider),
    );
    final count = data.value?.$1.$2.length;

    return Scaffold(
      appBar: AppHeader(title: count == null ? '댓글' : '댓글 $count'),
      body: AsyncBody(
        value: data,
        onRetry: () => ref.invalidate(photoCommentsProvider(widget.photoId)),
        builder: (data) {
          final ((photo, comments), family) = data;
          final uploader = family.memberById(photo.uploaderId);

          return Column(
            children: [
              Expanded(
                child: ListView(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                      child: Row(
                        spacing: 12,
                        children: [
                          SizedBox(
                            width: 56,
                            child: AlbumPhoto(
                              photo: photo,
                              radius: AppSizes.radiusPhoto,
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 2,
                              children: [
                                Text(
                                  photo.caption ?? '설명 없는 사진',
                                  style: AppText.rowTitle,
                                ),
                                Text(
                                  [
                                    uploader.displayName,
                                    KDate.monthDay(photo.takenAt),
                                    ?photo.place,
                                  ].join(', '),
                                  style: AppText.caption,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.grey100),
                    if (comments.isEmpty)
                      const EmptyState(
                        icon: FlatIconAsset.memo,
                        message: '첫 댓글을 남겨 주세요',
                        compact: true,
                      ),
                    for (final comment in comments)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 10,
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
                                    '${family.memberById(comment.authorId).displayName}  ${comment.timeLabel}',
                                    style: AppText.captionStrong,
                                  ),
                                  Text(comment.text, style: AppText.row),
                                ],
                              ),
                            ),
                            if (comment.authorId == family.me.id)
                              TextLink(
                                label: '지우기',
                                onPressed: () => _deleteComment(comment),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              DecoratedBox(
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: AppColors.grey100)),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: FilledField(
                      controller: _text,
                      hint: '댓글 달기',
                      background: AppColors.grey100,
                      trailing: IconButton(
                        tooltip: '보내기',
                        onPressed: _send,
                        icon: const Icon(
                          Icons.arrow_upward_rounded,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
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
