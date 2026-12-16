import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/data/async_combine.dart';
import '../../../core/device/gallery.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/util/date_format.dart';
import '../../../core/widgets/widgets.dart';
import '../../family/data/family_models.dart';
import '../../family/family_providers.dart';
import '../album_providers.dart';
import '../data/album_models.dart';
import 'album_photo.dart';
import 'folder_screens.dart';

/// 4-6. 사진 상세. 어두운 바탕, 같은 폴더 사진을 옆으로 넘겨 본다.
class PhotoDetailScreen extends ConsumerWidget {
  const PhotoDetailScreen({super.key, required this.photoId});

  final String photoId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = combineAsync(
      ref.watch(photoProvider(photoId)),
      ref.watch(currentFamilyProvider),
    );

    return Scaffold(
      backgroundColor: AppColors.grey900,
      body: AsyncBody(
        value: data,
        onRetry: () => ref.invalidate(photoProvider(photoId)),
        builder: (data) {
          final (photo, family) = data;
          if (photo.folderId == null) {
            return _Viewer(photos: [photo], initialIndex: 0, family: family);
          }
          final siblings = ref.watch(folderPhotosProvider(photo.folderId!));
          return AsyncBody(
            value: siblings,
            builder: (photos) {
              final index = photos.indexWhere((p) => p.id == photo.id);
              return _Viewer(
                photos: photos,
                initialIndex: index < 0 ? 0 : index,
                family: family,
                folderName: ref
                    .watch(folderProvider(photo.folderId!))
                    .value
                    ?.name,
              );
            },
          );
        },
      ),
    );
  }
}

class _Viewer extends ConsumerStatefulWidget {
  const _Viewer({
    required this.photos,
    required this.initialIndex,
    required this.family,
    this.folderName,
  });

  final List<Photo> photos;
  final int initialIndex;
  final Family family;
  final String? folderName;

  @override
  ConsumerState<_Viewer> createState() => _ViewerState();
}

class _ViewerState extends ConsumerState<_Viewer> {
  late final _controller = PageController(initialPage: widget.initialIndex);
  late int _index = widget.initialIndex;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _heart(Photo photo) async {
    await ref.read(albumRepositoryProvider).toggleHeart(photo.id);
    ref.invalidate(photoProvider);
    ref.invalidate(folderPhotosProvider);
  }

  Future<void> _save(Photo photo) async {
    // 목 데이터 사진은 파일이 없다. 서버에 붙으면 모든 사진에 주소가 있다.
    if (photo.url == null && photo.localPath == null) {
      showNoticeToast(context, '이 사진은 저장할 파일이 없어요');
      return;
    }
    try {
      final saved = await savePhotoToGallery(
        url: photo.url,
        localPath: photo.localPath,
      );
      if (!mounted) {
        return;
      }
      if (saved) {
        showSuccessToast(context, '사진첩에 저장했어요');
      } else {
        showNoticeToast(context, '사진첩 권한을 허용하면 저장할 수 있어요');
      }
    } on Exception {
      if (mounted) {
        showNoticeToast(context, '사진을 저장하지 못했어요. 잠시 뒤에 다시 해 주세요');
      }
    }
  }

  Future<void> _menu(Photo photo) async {
    final picked = await showActionSheet(
      context,
      title: '내가 올린 사진',
      actions: const [
        SheetAction('설명과 장소 고치기'),
        SheetAction('사진 지우기', danger: true),
      ],
    );
    if (!mounted || picked == null) {
      return;
    }
    final repository = ref.read(albumRepositoryProvider);
    if (picked == 0) {
      final values = await showTextFieldsSheet(
        context,
        title: '사진 설명',
        fields: [
          SheetTextField(label: '설명', initial: photo.caption, hint: '아침 산책길'),
          SheetTextField(label: '장소', initial: photo.place, hint: '한강공원'),
        ],
      );
      if (values == null) {
        return;
      }
      await repository.updatePhoto(
        photo.id,
        caption: values[0].isEmpty ? null : values[0],
        place: values[1].isEmpty ? null : values[1],
      );
      invalidateAlbum(ref);
      return;
    }
    final ok = await showConfirmDialog(
      context,
      title: '사진을 지울까요?',
      message: '가족 앨범에서 사라지고 하트와 댓글도 함께 지워져요.',
      confirmLabel: '지우기',
    );
    if (!ok) {
      return;
    }
    await repository.deletePhoto(photo.id);
    invalidateAlbum(ref);
    if (!mounted) {
      return;
    }
    showSuccessToast(context, '사진을 지웠어요');
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final photo = widget.photos[_index];
    final uploader = widget.family.memberById(photo.uploaderId);
    const light = AppColors.white;

    return SafeArea(
      child: Column(
        children: [
          AppHeader(
            leading: HeaderLeading.close,
            background: AppColors.grey900,
            foreground: light,
            title: '${_index + 1} / ${widget.photos.length}',
            actions: [
              if (photo.uploaderId == widget.family.me.id)
                IconButton(
                  tooltip: '사진 관리',
                  icon: const Icon(Icons.more_horiz_rounded, color: light),
                  onPressed: () => _menu(photo),
                ),
            ],
          ),
          Expanded(
            child: PageView.builder(
              controller: _controller,
              itemCount: widget.photos.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (context, i) => Center(
                child: InteractiveViewer(
                  child: AlbumPhoto(
                    photo: widget.photos[i],
                    radius: 0,
                    aspectRatio: 3 / 4,
                    full: true,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                Row(
                  spacing: 8,
                  children: [
                    Mascot(color: uploader.color, size: 24),
                    Expanded(
                      child: Text(
                        [
                          uploader.displayName,
                          '${KDate.monthDay(photo.takenAt)} ${KDate.time(photo.takenAt)}',
                          ?photo.place,
                        ].join(', '),
                        style: AppText.caption.copyWith(
                          color: AppColors.grey400,
                        ),
                      ),
                    ),
                  ],
                ),
                if (photo.caption != null)
                  Text(
                    photo.caption!,
                    style: AppText.body.copyWith(color: light),
                  ),
                if (widget.folderName != null)
                  Text(
                    widget.folderName!,
                    style: AppText.caption.copyWith(color: AppColors.grey500),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _DarkAction(
                  icon: photo.heartedByMe
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  label: '하트 ${photo.hearts}',
                  color: photo.heartedByMe ? AppColors.heart : light,
                  onTap: () => _heart(photo),
                ),
                _DarkAction(
                  icon: Icons.chat_bubble_outline_rounded,
                  label: '댓글 ${photo.commentCount}',
                  onTap: () => context.push(Routes.photoComments(photo.id)),
                ),
                _DarkAction(
                  icon: Icons.download_rounded,
                  label: '저장',
                  onTap: () => _save(photo),
                ),
                _DarkAction(
                  icon: Icons.folder_outlined,
                  label: '폴더',
                  onTap: () => showFolderPickSheet(
                    context,
                    ref,
                    photoIds: [photo.id],
                    currentFolderId: photo.folderId,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DarkAction extends StatelessWidget {
  const _DarkAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = AppColors.white,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return InkResponse(
      onTap: onTap,
      radius: 32,
      child: SizedBox(
        width: 72,
        height: 56,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 4,
          children: [
            Icon(icon, color: color, size: 24),
            Text(
              label,
              style: AppText.small.copyWith(color: AppColors.grey400),
            ),
          ],
        ),
      ),
    );
  }
}
