import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/data/async_combine.dart';
import '../../../core/device/gallery.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../album_providers.dart';
import '../data/album_models.dart';
import 'album_screen.dart';

/// 4-4. 새 폴더: 이름과 넣을 사진.
class FolderNewScreen extends ConsumerStatefulWidget {
  const FolderNewScreen({super.key, this.initialPhotoIds = const []});

  /// 폴더 고르기 시트에서 "새 폴더 만들기"로 들어오면 그 사진들이 골라진 채로 연다.
  final List<String> initialPhotoIds;

  @override
  ConsumerState<FolderNewScreen> createState() => _FolderNewScreenState();
}

class _FolderNewScreenState extends ConsumerState<FolderNewScreen>
    with SavingGuard {
  final _name = TextEditingController();
  late final Set<String> _selected = {...widget.initialPhotoIds};
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      setState(() => _error = '폴더 이름을 입력해 주세요');
      return;
    }
    await whileSaving(() async {
      final folder = await ref
          .read(albumRepositoryProvider)
          .createFolder(_name.text.trim(), _selected.toList());
      invalidateAlbum(ref);
      if (!mounted) {
        return;
      }
      showSuccessToast(context, '"${folder.name}" 폴더를 만들었어요');
      context.pushReplacement(Routes.folderDetail(folder.id));
    });
  }

  @override
  Widget build(BuildContext context) {
    final photos = ref.watch(recentPhotosProvider);

    return Scaffold(
      appBar: const AppHeader(title: '새 폴더', leading: HeaderLeading.close),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                  child: UnderlineField(
                    label: '폴더 이름',
                    controller: _name,
                    hint: '아빠 생신',
                    error: _error,
                    autofocus: true,
                    onChanged: (_) => setState(() => _error = null),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 10),
                  child: Row(
                    children: [
                      const Expanded(child: FieldLabel('넣을 사진')),
                      Text(
                        '${_selected.length}장 골랐어요',
                        style: AppText.captionStrong.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: AsyncBody(
                    value: photos,
                    onRetry: () => ref.invalidate(recentPhotosProvider),
                    builder: (photos) => PhotoGrid(
                      photos: photos,
                      selectedIds: _selected,
                      onTap: (photo) => setState(() {
                        if (!_selected.remove(photo.id)) {
                          _selected.add(photo.id);
                        }
                      }),
                    ),
                  ),
                ),
              ],
            ),
          ),
          BottomActionBar(
            children: [
              PillButton(label: '폴더 만들기', loading: saving, onPressed: _save),
            ],
          ),
        ],
      ),
    );
  }
}

/// 4-5. 폴더 상세. 길게 누르거나 "고르기"로 여러 장을 골라 옮기거나 저장한다.
class FolderDetailScreen extends ConsumerStatefulWidget {
  const FolderDetailScreen({super.key, required this.folderId});

  final String folderId;

  @override
  ConsumerState<FolderDetailScreen> createState() => _FolderDetailScreenState();
}

class _FolderDetailScreenState extends ConsumerState<FolderDetailScreen> {
  Set<String>? _selected;

  bool get _selecting => _selected != null;

  Future<void> _move() async {
    final ids = _selected!.toList();
    final moved = await showFolderPickSheet(
      context,
      ref,
      photoIds: ids,
      currentFolderId: widget.folderId,
    );
    if (moved && mounted) {
      setState(() => _selected = null);
    }
  }

  Future<void> _removeFromFolder() async {
    final ids = _selected!.toList();
    await ref.read(albumRepositoryProvider).removeFromFolder(ids);
    invalidateAlbum(ref);
    if (!mounted) {
      return;
    }
    showSuccessToast(context, '사진 ${ids.length}장을 폴더에서 뺐어요');
    setState(() => _selected = null);
  }

  Future<void> _saveSelected(List<Photo> photos) async {
    final picked = photos.where((p) => _selected!.contains(p.id)).toList();
    setState(() => _selected = null);
    var saved = 0;
    for (final photo in picked) {
      if (photo.url == null && photo.localPath == null) {
        continue;
      }
      try {
        final ok = await savePhotoToGallery(
          url: photo.url,
          localPath: photo.localPath,
        );
        if (!ok) {
          break;
        }
        saved++;
      } on Exception {
        // 한 장이 실패해도 나머지는 계속 받는다.
      }
    }
    if (!mounted) {
      return;
    }
    if (saved == 0) {
      showNoticeToast(context, '저장한 사진이 없어요. 사진첩 권한을 확인해 주세요');
      return;
    }
    showSuccessToast(context, '사진 $saved장을 사진첩에 저장했어요');
  }

  Future<void> _folderMenu(Folder folder) async {
    final picked = await showActionSheet(
      context,
      title: folder.name,
      actions: const [
        SheetAction('이름 바꾸기'),
        SheetAction('폴더 지우기', danger: true),
      ],
    );
    if (!mounted || picked == null) {
      return;
    }
    if (picked == 0) {
      final values = await showTextFieldsSheet(
        context,
        title: '폴더 이름 바꾸기',
        fields: [
          SheetTextField(label: '폴더 이름', initial: folder.name, required: true),
        ],
      );
      if (values == null) {
        return;
      }
      await ref
          .read(albumRepositoryProvider)
          .renameFolder(folder.id, values.first);
      invalidateAlbum(ref);
      return;
    }
    final ok = await showConfirmDialog(
      context,
      title: '"${folder.name}" 폴더를 지울까요?',
      message: '폴더만 지워요. 안에 있던 사진 ${folder.photoCount}장은 앨범에 그대로 남아요.',
      confirmLabel: '지우기',
    );
    if (!ok) {
      return;
    }
    await ref.read(albumRepositoryProvider).deleteFolder(folder.id);
    invalidateAlbum(ref);
    if (!mounted) {
      return;
    }
    showSuccessToast(context, '폴더를 지웠어요');
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final data = combineAsync(
      ref.watch(folderProvider(widget.folderId)),
      ref.watch(folderPhotosProvider(widget.folderId)),
    );

    final folder = data.value?.$1;
    final photos = data.value?.$2 ?? const <Photo>[];

    return Scaffold(
      appBar: AppHeader(
        actions: [
          TextLink(
            label: _selecting ? '취소' : '고르기',
            color: AppColors.grey700,
            bold: true,
            onPressed: () => setState(() => _selected = _selecting ? null : {}),
          ),
          if (folder != null && !folder.locked && !_selecting)
            IconButton(
              tooltip: '폴더 관리',
              icon: const Icon(Icons.more_horiz_rounded),
              onPressed: () => _folderMenu(folder),
            ),
        ],
      ),
      body: AsyncBody(
        value: data,
        onRetry: () => ref.invalidate(folderProvider(widget.folderId)),
        builder: (data) {
          final (folder, photos) = data;
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(folder.name, style: AppText.title),
                    Text(
                      ['${folder.photoCount}장', ?folder.rangeLabel].join(', '),
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
              if (photos.isEmpty)
                EmptyState(
                  icon: FlatIconAsset.album,
                  message: '이 폴더는 아직 비어 있어요',
                  actionLabel: '사진 올리기',
                  onAction: () => context.push(Routes.photoUpload),
                  compact: true,
                ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: PhotoGrid(
                  photos: photos,
                  selectedIds: _selected,
                  onTap: _selecting
                      ? (photo) => setState(() {
                          if (!_selected!.remove(photo.id)) {
                            _selected!.add(photo.id);
                          }
                        })
                      : null,
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: _selecting
          ? DecoratedBox(
              decoration: const BoxDecoration(
                color: AppColors.white,
                border: Border(top: BorderSide(color: AppColors.grey100)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
                  child: Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: Text(
                          '${_selected!.length}장 선택',
                          style: AppText.rowTitle,
                        ),
                      ),
                      if (folder?.locked == false)
                        PillButton(
                          label: '빼기',
                          small: true,
                          expand: false,
                          tone: ButtonTone.neutral,
                          onPressed: _selected!.isEmpty
                              ? null
                              : _removeFromFolder,
                        ),
                      PillButton(
                        label: '옮기기',
                        small: true,
                        expand: false,
                        tone: ButtonTone.neutral,
                        onPressed: _selected!.isEmpty ? null : _move,
                      ),
                      PillButton(
                        label: '저장',
                        small: true,
                        expand: false,
                        onPressed: _selected!.isEmpty
                            ? null
                            : () => _saveSelected(photos),
                      ),
                    ],
                  ),
                ),
              ),
            )
          : null,
    );
  }
}

/// 4-8. 폴더 고르기 시트. 옮겼으면 true.
Future<bool> showFolderPickSheet(
  BuildContext context,
  WidgetRef ref, {
  required List<String> photoIds,
  String? currentFolderId,
}) async {
  final picked = await showAppSheet<String>(
    context,
    title: '어느 폴더에 넣을까요?',
    builder: (context) => _FolderPickBody(currentFolderId: currentFolderId),
  );
  if (picked == null) {
    return false;
  }
  if (picked == _FolderPickBody.newFolder) {
    if (context.mounted) {
      context.push(Routes.folderNew, extra: photoIds);
    }
    return false;
  }
  await ref.read(albumRepositoryProvider).moveToFolder(photoIds, picked);
  invalidateAlbum(ref);
  if (context.mounted) {
    showSuccessToast(context, '사진 ${photoIds.length}장을 옮겼어요');
  }
  return true;
}

class _FolderPickBody extends ConsumerStatefulWidget {
  const _FolderPickBody({this.currentFolderId});

  static const newFolder = '__new__';

  final String? currentFolderId;

  @override
  ConsumerState<_FolderPickBody> createState() => _FolderPickBodyState();
}

class _FolderPickBodyState extends ConsumerState<_FolderPickBody> {
  late String? _picked = widget.currentFolderId;

  @override
  Widget build(BuildContext context) {
    final folders = ref.watch(foldersProvider);

    return AsyncBody(
      value: folders,
      builder: (folders) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final Folder folder in folders)
                  SheetCheckRow(
                    title: folder.name,
                    subtitle: '${folder.photoCount}장',
                    selected: folder.id == _picked,
                    onTap: () => setState(() => _picked = folder.id),
                    leading: SizedBox(
                      width: 44,
                      child: folder.covers.isEmpty
                          ? const PhotoTile(colorSeed: 5, radius: 8)
                          : PhotoTile(
                              colorSeed: folder.covers.first.colorSeed,
                              radius: AppSizes.radiusPhoto,
                            ),
                    ),
                  ),
              ],
            ),
          ),
          BottomActionBar(
            children: [
              PillButton(
                label: '새 폴더 만들기',
                tone: ButtonTone.neutral,
                onPressed: () =>
                    Navigator.of(context).pop(_FolderPickBody.newFolder),
              ),
              PillButton(
                label: '이 폴더에 넣기',
                onPressed: _picked == null
                    ? null
                    : () => Navigator.of(context).pop(_picked),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
