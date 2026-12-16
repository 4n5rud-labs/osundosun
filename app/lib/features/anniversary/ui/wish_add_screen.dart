import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/device/photo_pick.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../anniversary_providers.dart';
import '../data/anniversary_models.dart';

/// 위시 사진: 서버 주소면 내려받고, 방금 고른 파일이면 그 파일을 그린다.
ImageProvider? wishImage(String? photoPath) {
  if (photoPath == null) {
    return null;
  }
  if (photoPath.startsWith('http')) {
    return NetworkImage(photoPath);
  }
  return FileImage(File(photoPath));
}

/// 3-12. 내 위시리스트 올리기. [wishId]가 있으면 고치기(3-12b)이고 아래에 지우기가 있다.
class WishAddScreen extends ConsumerWidget {
  const WishAddScreen({super.key, this.wishId});

  final String? wishId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = wishId;
    if (id == null) {
      return const _WishForm();
    }
    final wish = ref.watch(wishProvider(id));
    if (wish case AsyncData(:final value)) {
      return _WishForm(initial: value);
    }
    return Scaffold(
      appBar: const AppHeader(title: '위시 고치기', leading: HeaderLeading.close),
      body: AsyncBody(
        value: wish,
        onRetry: () => ref.invalidate(wishProvider(id)),
        builder: (_) => const SizedBox.shrink(),
      ),
    );
  }
}

class _WishForm extends ConsumerStatefulWidget {
  const _WishForm({this.initial});

  final Wish? initial;

  @override
  ConsumerState<_WishForm> createState() => _WishFormState();
}

class _WishFormState extends ConsumerState<_WishForm> with SavingGuard {
  late final _title = TextEditingController(text: widget.initial?.title);
  late final _price = TextEditingController(
    text: widget.initial?.price == null ? null : '${widget.initial!.price}',
  );
  late final _link = TextEditingController(text: widget.initial?.link);
  late final _note = TextEditingController(text: widget.initial?.note);
  late String? _photoPath = widget.initial?.photoPath;
  String? _error;

  Future<void> _pickPhoto() async {
    final picked = await PhotoPick.one();
    if (picked.isNotEmpty && mounted) {
      setState(() => _photoPath = picked.first.path);
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _price.dispose();
    _link.dispose();
    _note.dispose();
    super.dispose();
  }

  String? _trimmed(TextEditingController c) =>
      c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _save() async {
    if (_title.text.trim().isEmpty) {
      setState(() => _error = '갖고 싶은 것을 입력해 주세요');
      return;
    }
    await whileSaving(() async {
      final price = int.tryParse(_price.text.replaceAll(RegExp(r'[^0-9]'), ''));
      final draft = WishDraft(
        title: _title.text.trim(),
        price: price,
        link: _trimmed(_link),
        note: _trimmed(_note),
        photoPath: _photoPath,
      );
      final repository = ref.read(anniversaryRepositoryProvider);
      final initial = widget.initial;
      if (initial == null) {
        await repository.addWish(draft);
      } else {
        await repository.updateWish(initial.id, draft);
        ref.invalidate(wishProvider(initial.id));
      }
      ref
        ..invalidate(wishCountsProvider)
        ..invalidate(wishesOfProvider);
      if (!mounted) {
        return;
      }
      showSuccessToast(context, initial == null ? '위시리스트에 올렸어요' : '위시를 고쳤어요');
      context.pop();
    });
  }

  Future<void> _delete() async {
    final initial = widget.initial!;
    final ok = await showConfirmDialog(
      context,
      title: '위시를 지울까요?',
      message: '가족이 보는 내 위시리스트에서 사라져요.',
      confirmLabel: '지우기',
    );
    if (!ok) {
      return;
    }
    await ref.read(anniversaryRepositoryProvider).deleteWish(initial.id);
    ref
      ..invalidate(wishCountsProvider)
      ..invalidate(wishesOfProvider);
    if (!mounted) {
      return;
    }
    showSuccessToast(context, '위시를 지웠어요');
    // 고치기 화면과 상세 화면을 함께 닫고 목록으로 돌아간다.
    final router = GoRouter.of(context);
    router.pop();
    if (router.canPop()) {
      router.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppHeader(
        title: widget.initial == null ? '내 위시리스트' : '위시 고치기',
        leading: HeaderLeading.close,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.formPadding,
              ),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: _PhotoSlot(
                    image: wishImage(_photoPath),
                    onPick: _pickPhoto,
                    onRemove: _photoPath == null
                        ? null
                        : () => setState(() => _photoPath = null),
                  ),
                ),
                const SizedBox(height: 20),
                UnderlineField(
                  label: '갖고 싶은 것',
                  controller: _title,
                  hint: '등산 스틱',
                  error: _error,
                  onChanged: (_) => setState(() => _error = null),
                ),
                const SizedBox(height: 20),
                FilledField(
                  label: '가격 (선택)',
                  controller: _price,
                  hint: '89,000원',
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                FilledField(
                  label: '상품 링크 (선택)',
                  controller: _link,
                  hint: '쇼핑몰 주소를 붙여 넣어요',
                  keyboardType: TextInputType.url,
                  trailing: IconButton(
                    tooltip: '붙여 넣기',
                    icon: const Icon(
                      Icons.content_paste_rounded,
                      size: 20,
                      color: AppColors.grey600,
                    ),
                    onPressed: () async {
                      final data = await Clipboard.getData('text/plain');
                      if (data?.text != null) {
                        _link.text = data!.text!;
                      }
                    },
                  ),
                ),
                const SizedBox(height: 16),
                FilledField(
                  label: '한마디 (선택)',
                  controller: _note,
                  hint: '가볍고 접히는 걸로',
                  maxLines: 3,
                ),
                const SizedBox(height: 16),
                if (widget.initial != null)
                  Center(
                    child: TextLink(
                      label: '위시 지우기',
                      color: AppColors.dangerInk,
                      onPressed: _delete,
                    ),
                  ),
              ],
            ),
          ),
          BottomActionBar(
            children: [
              PillButton(
                label: widget.initial == null ? '목록에 올리기' : '저장하기',
                loading: saving,
                onPressed: _save,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 사진 한 칸. 고르기 전에는 연회색 칸에 + 표시, 고른 뒤에는 사진과 빼기 버튼.
class _PhotoSlot extends StatelessWidget {
  const _PhotoSlot({required this.image, required this.onPick, this.onRemove});

  final ImageProvider? image;
  final VoidCallback onPick;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppSizes.radiusCard);
    return SizedBox(
      width: 88,
      height: 88,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Material(
              color: AppColors.grey100,
              borderRadius: radius,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onPick,
                child: image == null
                    ? const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: 4,
                        children: [
                          Icon(Icons.add_rounded, color: AppColors.grey600),
                          Text('사진', style: AppText.caption),
                        ],
                      )
                    : Ink.image(image: image!, fit: BoxFit.cover),
              ),
            ),
          ),
          if (onRemove != null)
            Positioned(
              top: -6,
              right: -6,
              child: IconButton.filled(
                tooltip: '사진 빼기',
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.grey900,
                  minimumSize: const Size(28, 28),
                  padding: EdgeInsets.zero,
                ),
                iconSize: 16,
                icon: const Icon(Icons.close_rounded, color: AppColors.white),
                onPressed: onRemove,
              ),
            ),
        ],
      ),
    );
  }
}
