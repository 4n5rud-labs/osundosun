import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/device/gallery.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../data/export_repository.dart';
import '../export_providers.dart';

/// 5-19. 사진과 메모 전체 내려받기. 사진은 휴대폰 사진첩 "오손도손" 앨범에,
/// 메모는 글 파일 하나로 만들어 공유 시트로 넘긴다(내 파일, 카톡, 메일 어디든 저장).
class ExportScreen extends ConsumerStatefulWidget {
  const ExportScreen({super.key});

  @override
  ConsumerState<ExportScreen> createState() => _ExportScreenState();
}

enum _Phase { ready, running, done }

class _ExportScreenState extends ConsumerState<ExportScreen> {
  _Phase _phase = _Phase.ready;
  int _done = 0;
  int _failed = 0;
  bool _denied = false;

  /// 사진 주소를 새로 받는 묶음 크기. 서버 ExportPhotoUrlsRequest의 상한(200)과 같다.
  static const _refreshBatch = 200;

  /// 만료 몇 분 전에 미리 새로 받는다. 받는 도중에 만료되지 않게.
  static const _refreshMargin = Duration(minutes: 5);

  /// 하나씩 받아 사진첩에 저장한다. 사진이 많으면 한 시간이 넘게 걸릴 수 있다.
  /// 주소 만료가 가까워지면 남은 사진 중 앞의 200장 주소를 새로 받는다. 받기가 실패하면(만료 403 등) 그 장만 새 주소로 한 번 더 받는다.
  Future<void> _run(ExportBundle bundle) async {
    setState(() {
      _phase = _Phase.running;
      _done = 0;
      _failed = 0;
      _denied = false;
    });
    final repository = ref.read(exportRepositoryProvider);
    final fresh = <String, String>{};
    var expiresAt = bundle.urlsExpireAt;
    final photos = bundle.photos;
    for (var index = 0; index < photos.length; index++) {
      if (!mounted) {
        return;
      }
      final photo = photos[index];
      if (photo.url == null && photo.localPath == null) {
        setState(() => _failed++);
        continue;
      }
      final id = photo.id;
      if (id != null &&
          expiresAt != null &&
          DateTime.now().isAfter(expiresAt.subtract(_refreshMargin)) &&
          !fresh.containsKey(id)) {
        try {
          final next = await repository.freshUrls([
            for (final item in photos.skip(index).take(_refreshBatch))
              if (item.id != null) item.id!,
          ]);
          fresh.addAll(next.urls);
          expiresAt = next.expiresAt;
        } on Exception catch (error) {
          debugPrint('내려받기 주소 새로 받기 실패: $error');
        }
      }
      try {
        final saved = await _save(photo, fresh[id] ?? photo.url);
        if (!saved) {
          setState(() => _denied = true);
          break;
        }
        setState(() => _done++);
      } on Exception {
        // 주소가 그새 만료됐을 수 있다. 이 장만 새 주소로 한 번 더 받는다.
        final retried = id != null && await _retryWithFreshUrl(photo, id);
        setState(() => retried ? _done++ : _failed++);
      }
    }
    if (!mounted) {
      return;
    }
    setState(() => _phase = _Phase.done);
  }

  Future<bool> _save(ExportPhoto photo, String? url) =>
      savePhotoToGallery(url: url, localPath: photo.localPath);

  Future<bool> _retryWithFreshUrl(ExportPhoto photo, String id) async {
    try {
      final next = await ref.read(exportRepositoryProvider).freshUrls([id]);
      final url = next.urls[id];
      if (url == null) {
        return false;
      }
      return await _save(photo, url);
    } on Exception {
      return false;
    }
  }

  Future<void> _shareMemos(ExportBundle bundle) async {
    final file = File(
      '${Directory.systemTemp.path}/${bundle.familyName} 메모.txt',
    );
    await file.writeAsString(bundle.memoText);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        subject: '${bundle.familyName} 메모',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bundle = ref.watch(exportBundleProvider);

    return Scaffold(
      appBar: const AppHeader(title: '전체 내려받기'),
      body: AsyncBody(
        value: bundle,
        onRetry: () => ref.invalidate(exportBundleProvider),
        builder: (bundle) {
          final total = bundle.photos.length;
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSizes.formPadding,
                  ),
                  children: [
                    const SizedBox(height: 8),
                    Text('사진 $total장', style: AppText.title),
                    const SizedBox(height: 4),
                    Text(
                      '휴대폰 사진첩의 "$galleryAlbum" 앨범에 저장해요.',
                      style: AppText.body.copyWith(color: AppColors.grey700),
                    ),
                    if (_phase != _Phase.ready) ...[
                      const SizedBox(height: 20),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: total == 0 ? 1 : (_done + _failed) / total,
                          minHeight: 8,
                          color: AppColors.primary,
                          backgroundColor: AppColors.grey100,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(_progressText(total), style: AppText.label),
                    ],
                    const SizedBox(height: 32),
                    Text('메모 ${bundle.memoCount}개', style: AppText.title),
                    const SizedBox(height: 4),
                    Text(
                      '내가 볼 수 있는 메모를 글 파일 하나로 묶어요.',
                      style: AppText.body.copyWith(color: AppColors.grey700),
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: PillButton(
                        label: '메모 파일 받기',
                        small: true,
                        expand: false,
                        tone: ButtonTone.neutral,
                        onPressed: bundle.memoCount == 0
                            ? null
                            : () => _shareMemos(bundle),
                      ),
                    ),
                  ],
                ),
              ),
              BottomActionBar(
                children: [
                  PillButton(
                    label: switch (_phase) {
                      _Phase.ready => '사진 저장 시작',
                      _Phase.running => '저장하는 중',
                      _Phase.done => '다시 저장하기',
                    },
                    loading: _phase == _Phase.running,
                    onPressed: _phase == _Phase.running || total == 0
                        ? null
                        : () => _run(bundle),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  String _progressText(int total) {
    if (_denied) {
      return '사진첩 권한이 없어서 멈췄어요. 설정에서 사진 권한을 허용해 주세요.';
    }
    final failed = _failed == 0 ? '' : ', $_failed장은 받지 못했어요';
    if (_phase == _Phase.done) {
      return '$_done장을 저장했어요$failed.';
    }
    return '$total장 중 $_done장 저장$failed';
  }
}
