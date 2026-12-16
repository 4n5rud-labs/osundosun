import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/data/app_failure.dart';
import '../../../core/device/photo_pick.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/widgets/widgets.dart';
import '../album_providers.dart';
import '../data/album_models.dart';

/// 4-9. 사진 올리기. 들어오면 바로 갤러리를 연다.
class PhotoUploadScreen extends ConsumerStatefulWidget {
  const PhotoUploadScreen({super.key});

  @override
  ConsumerState<PhotoUploadScreen> createState() => _PhotoUploadScreenState();
}

class _PhotoUploadScreenState extends ConsumerState<PhotoUploadScreen> {
  final _caption = TextEditingController();
  final List<XFile> _files = [];
  bool _asTodayPick = true;

  /// null이면 폴더 없이 날짜로만.
  String? _folderId;
  bool _uploading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _pick());
  }

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  /// 사진 고르기. 중복 호출과 실패 안내는 [PhotoPick]이 맡는다.
  /// 이미 고른 장수를 빼고 남은 만큼만 고르게 한다. 서버가 한 번에 [maxUploadPhotos]장까지 받기 때문이다.
  /// 예전에는 제한 없이 고르게 해서, 40장을 다 올린 뒤에 서버가 거절해 데이터만 쓰고 한 장도 안 남았다.
  Future<void> _pick() async {
    final left = maxUploadPhotos - _files.length;
    if (left <= 0) {
      showAppNotice('한 번에 $maxUploadPhotos장까지 올릴 수 있어요');
      return;
    }
    final picked = await PhotoPick.many(limit: left);
    if (picked.isNotEmpty && mounted) {
      setState(() => _files.addAll(picked));
    }
  }

  /// 올린 장수와 전체. 올리는 동안 버튼에 "올리는 중 12/30"으로 보여 준다.
  int _sent = 0;
  int _total = 0;

  Future<void> _upload() async {
    setState(() {
      _uploading = true;
      _sent = 0;
      _total = _files.length;
    });
    try {
      final result = await ref
          .read(albumRepositoryProvider)
          .upload(
            UploadDraft(
              filePaths: _files.map((f) => f.path).toList(),
              caption: _caption.text.trim().isEmpty
                  ? null
                  : _caption.text.trim(),
              folderId: _folderId,
              asTodayPick: _asTodayPick,
            ),
            onProgress: (done, total) {
              if (mounted) {
                setState(() {
                  _sent = done;
                  _total = total;
                });
              }
            },
          );
      invalidateAlbum(ref);
      if (!mounted) {
        return;
      }
      final uploaded = result.photos;
      final router = GoRouter.of(context);
      if (result.todayPickFailed) {
        // 사진은 올라갔으니 다시 올리게 하지 않는다. 오늘의 한 장은 사진 화면에서 다시 고를 수 있다.
        showAppNotice(
          '사진 ${uploaded.length}장을 올렸어요. 오늘의 한 장은 사진을 열어 다시 골라 주세요',
        );
      } else {
        showSuccessToast(
          context,
          '사진 ${uploaded.length}장을 올렸어요',
          actionLabel: '보기',
          onAction: () => router.push(Routes.photoDetail(uploaded.first.id)),
        );
      }
      setState(() => _uploading = false);
      context.pop();
    } on Exception catch (error) {
      debugPrint('사진 올리기 실패: $error');
      if (mounted) {
        setState(() => _uploading = false);
      }
      // 서버가 알려 준 이유(용량 초과, 권한 없음 등)가 있으면 그 문장을 쓴다.
      showErrorBanner(
        error is AppFailure ? error.notice : '사진을 올리지 못했어요',
        actionLabel: '다시 시도',
        onAction: _upload,
      );
    }
  }

  /// 버튼 글. 올리는 중에는 몇 장째인지 보여 준다. 30장이면 몇 분 걸릴 수 있어서 멈춘 것처럼 보이지 않게 한다.
  String _uploadLabel() {
    if (_uploading) {
      if (_sent >= _total) {
        return '마무리하는 중';
      }
      return '올리는 중 $_sent/$_total';
    }
    if (_files.isEmpty) {
      return '사진을 골라 주세요';
    }
    return '${_files.length}장 올리기';
  }

  @override
  Widget build(BuildContext context) {
    final folders = ref.watch(foldersProvider).value ?? const <Folder>[];

    // 올리는 동안 뒤로 가기를 막는다. 나가면 올리기가 중간에 끊기고, 이미 올린 파일만 남는다.
    return PopScope(
      canPop: !_uploading,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          showAppNotice('사진을 다 올릴 때까지 기다려 주세요');
        }
      },
      child: _body(context, folders),
    );
  }

  Widget _body(BuildContext context, List<Folder> folders) {
    return Scaffold(
      appBar: AppHeader(
        title: '사진 올리기',
        leading: HeaderLeading.close,
        onLeading: _uploading
            ? () => showAppNotice('사진을 다 올릴 때까지 기다려 주세요')
            : null,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.formPadding,
              ),
              children: [
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                  children: [
                    for (final file in _files)
                      _PickedThumb(
                        file: file,
                        onRemove: _uploading
                            ? null
                            : () => setState(() => _files.remove(file)),
                      ),
                    if (_files.length < maxUploadPhotos && !_uploading)
                      Material(
                        color: AppColors.grey100,
                        borderRadius: BorderRadius.circular(
                          AppSizes.radiusTile,
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(
                            AppSizes.radiusTile,
                          ),
                          onTap: _pick,
                          child: const Icon(
                            Icons.add_rounded,
                            color: AppColors.grey500,
                            size: 28,
                            semanticLabel: '더 고르기',
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                FilledField(
                  controller: _caption,
                  hint: '한 줄 남기기 (선택)',
                  maxLines: 2,
                  background: AppColors.grey100,
                ),
                const SizedBox(height: 8),
                SwitchRow(
                  padding: EdgeInsets.zero,
                  title: '오늘의 한 장으로 올리기',
                  subtitle: '첫 장이 가족 홈에 오늘 하루 보여요',
                  value: _asTodayPick,
                  onChanged: (v) => setState(() => _asTodayPick = v),
                ),
                const SizedBox(height: 12),
                const FieldLabel('폴더'),
                const SizedBox(height: 10),
                ChipWrap(
                  children: [
                    SelectChip(
                      label: '폴더 없이 날짜로만',
                      selected: _folderId == null,
                      onTap: () => setState(() => _folderId = null),
                    ),
                    for (final folder in folders)
                      SelectChip(
                        label: folder.name,
                        selected: _folderId == folder.id,
                        onTap: () => setState(() => _folderId = folder.id),
                      ),
                    SelectChip(
                      label: '새 폴더',
                      leading: const Icon(
                        Icons.add_rounded,
                        size: 16,
                        color: AppColors.grey700,
                      ),
                      selected: false,
                      onTap: () => context.push(Routes.folderNew),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
          BottomActionBar(
            children: [
              PillButton(
                label: _uploadLabel(),
                onPressed: _files.isEmpty || _uploading ? null : _upload,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PickedThumb extends StatelessWidget {
  const _PickedThumb({required this.file, required this.onRemove});

  final XFile file;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppSizes.radiusTile),
          child: Image.file(File(file.path), fit: BoxFit.cover),
        ),
        Positioned(
          top: 0,
          right: 0,
          child: IconButton(
            tooltip: '빼기',
            onPressed: onRemove,
            icon: Container(
              width: 22,
              height: 22,
              decoration: const BoxDecoration(
                color: Color(0x99191F28),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.close_rounded,
                size: 14,
                color: AppColors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
