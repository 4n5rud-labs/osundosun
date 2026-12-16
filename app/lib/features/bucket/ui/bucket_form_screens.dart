import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/data/async_combine.dart';
import '../../../core/device/photo_pick.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/util/date_format.dart';
import '../../../core/widgets/widgets.dart';
import '../../album/album_providers.dart';
import '../../calendar/ui/date_time_sheets.dart';
import '../../family/data/family_models.dart';
import '../../family/family_providers.dart';
import '../bucket_providers.dart';
import '../data/bucket_models.dart';

/// 4-12. 같이 하고 싶은 것 올리기. [itemId]가 있으면 고치기(4-12b)이고 아래에 지우기가 있다.
class BucketAddScreen extends ConsumerWidget {
  const BucketAddScreen({super.key, this.itemId});

  final String? itemId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = itemId;
    if (id == null) {
      return Scaffold(
        appBar: const AppHeader(
          title: '같이 하고 싶은 것',
          leading: HeaderLeading.close,
        ),
        body: AsyncBody(
          value: ref.watch(currentFamilyProvider),
          builder: (family) => _BucketAddForm(family: family),
        ),
      );
    }
    return Scaffold(
      appBar: const AppHeader(title: '버킷 고치기', leading: HeaderLeading.close),
      body: AsyncBody(
        value: combineAsync(
          ref.watch(currentFamilyProvider),
          ref.watch(bucketItemProvider(id)),
        ),
        onRetry: () => ref.invalidate(bucketItemProvider(id)),
        builder: (data) => _BucketAddForm(family: data.$1, initial: data.$2),
      ),
    );
  }
}

class _BucketAddForm extends ConsumerStatefulWidget {
  const _BucketAddForm({required this.family, this.initial});

  final Family family;
  final BucketItem? initial;

  @override
  ConsumerState<_BucketAddForm> createState() => _BucketAddFormState();
}

class _BucketAddFormState extends ConsumerState<_BucketAddForm>
    with SavingGuard {
  late final _title = TextEditingController(text: widget.initial?.title);
  late final Set<String> _with = _initialWith();
  late BucketWhen _when = widget.initial?.when ?? BucketWhen.someday;

  /// 고칠 때 "다 같이"(빈 목록)는 모두를 고른 것으로 보여 준다.
  Set<String> _initialWith() {
    final initial = widget.initial;
    if (initial == null) {
      return {widget.family.me.id};
    }
    if (initial.withIds.isEmpty) {
      return widget.family.members.map((m) => m.id).toSet();
    }
    return initial.withIds.toSet();
  }

  String? _error;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  bool get _everyone => _with.length == widget.family.members.length;

  Future<void> _save() async {
    if (_title.text.trim().isEmpty) {
      setState(() => _error = '같이 하고 싶은 것을 입력해 주세요');
      return;
    }
    await whileSaving(() async {
      final draft = BucketDraft(
        title: _title.text.trim(),
        withIds: _everyone ? const [] : _with.toList(),
        when: _when,
      );
      final repository = ref.read(bucketRepositoryProvider);
      final initial = widget.initial;
      if (initial == null) {
        await repository.add(draft);
      } else {
        await repository.update(initial.id, draft);
      }
      invalidateBucket(ref);
      if (!mounted) {
        return;
      }
      showSuccessToast(context, initial == null ? '버킷리스트에 올렸어요' : '버킷을 고쳤어요');
      context.pop();
    });
  }

  Future<void> _delete() async {
    final initial = widget.initial!;
    final ok = await showConfirmDialog(
      context,
      title: '버킷을 지울까요?',
      message: '나도, 한마디도 함께 사라져요. 해냈어요 사진은 앨범에 남아요.',
      confirmLabel: '지우기',
    );
    if (!ok) {
      return;
    }
    await ref.read(bucketRepositoryProvider).delete(initial.id);
    invalidateBucket(ref);
    if (!mounted) {
      return;
    }
    showSuccessToast(context, '버킷을 지웠어요');
    final router = GoRouter.of(context);
    router.pop();
    if (router.canPop()) {
      router.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.formPadding,
            ),
            children: [
              const SizedBox(height: 8),
              UnderlineField(
                label: '뭘 같이 하고 싶어요?',
                controller: _title,
                hint: '아빠랑 지리산 종주',
                error: _error,
                autofocus: widget.initial == null,
                onChanged: (_) => setState(() => _error = null),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  const Expanded(child: FieldLabel('누구랑')),
                  TextLink(
                    label: '다 같이',
                    bold: true,
                    color: _everyone ? AppColors.primary : AppColors.grey600,
                    onPressed: () => setState(() {
                      _with
                        ..clear()
                        ..addAll(widget.family.members.map((m) => m.id));
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // 가족이 많으면 줄을 바꾼다. Row였을 때 20명 넘는 가족에서 오른쪽으로 넘쳤다.
              Wrap(
                alignment: WrapAlignment.spaceAround,
                spacing: 8,
                runSpacing: 12,
                children: [
                  for (final member in widget.family.members)
                    MemberToggle(
                      color: member.color,
                      name: member.displayName,
                      selected: _with.contains(member.id),
                      onTap: () => setState(() {
                        if (!_with.remove(member.id)) {
                          _with.add(member.id);
                        }
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              const FieldLabel('언제쯤'),
              const SizedBox(height: 10),
              ChipWrap(
                children: [
                  for (final when in BucketWhen.values)
                    SelectChip(
                      label: when.label,
                      selected: when == _when,
                      onTap: () => setState(() => _when = when),
                    ),
                ],
              ),
              if (widget.initial != null) ...[
                const SizedBox(height: 32),
                Center(
                  child: TextLink(
                    label: '버킷 지우기',
                    color: AppColors.dangerInk,
                    onPressed: _delete,
                  ),
                ),
              ],
            ],
          ),
        ),
        BottomActionBar(
          children: [
            PillButton(
              label: widget.initial == null ? '리스트에 올리기' : '저장하기',
              loading: saving,
              onPressed: _save,
            ),
          ],
        ),
      ],
    );
  }
}

/// 4-13. 해냈어요! 사진과 한마디를 남기면 앨범에도 들어간다.
class BucketDoneScreen extends ConsumerStatefulWidget {
  const BucketDoneScreen({super.key, required this.itemId});

  final String itemId;

  @override
  ConsumerState<BucketDoneScreen> createState() => _BucketDoneScreenState();
}

class _BucketDoneScreenState extends ConsumerState<BucketDoneScreen>
    with SavingGuard {
  final _note = TextEditingController();
  final List<XFile> _photos = [];
  DateTime _date = DateTime.now();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _addPhotos() async {
    final picked = await PhotoPick.many();
    if (picked.isNotEmpty && mounted) {
      setState(() => _photos.addAll(picked));
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDateSheet(
      context,
      initial: _date,
      allowLunar: false,
      title: '언제 해냈나요?',
    );
    if (picked != null) {
      setState(() => _date = picked.date);
    }
  }

  Future<void> _save() async {
    await whileSaving(() async {
      await ref
          .read(bucketRepositoryProvider)
          .complete(
            widget.itemId,
            date: _date,
            note: _note.text.trim().isEmpty ? null : _note.text.trim(),
            photoPaths: _photos.map((p) => p.path).toList(),
          );
      invalidateBucket(ref);
      invalidateAlbum(ref);
      if (!mounted) {
        return;
      }
      showSuccessToast(context, '가족에게 자랑했어요');
      context.pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = combineAsync(
      ref.watch(bucketItemProvider(widget.itemId)),
      combineAsync(
        ref.watch(bucketItemsProvider),
        ref.watch(currentFamilyProvider),
      ),
    );

    return Scaffold(
      appBar: const AppHeader(leading: HeaderLeading.close),
      body: AsyncBody(
        value: data,
        builder: (data) {
          final (item, (items, family)) = data;
          final doneCount = items.where((i) => i.done).length + 1;
          final people = item.withIds.isEmpty
              ? family.members
              : item.withIds.map(family.memberById).toList();

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSizes.formPadding,
                  ),
                  children: [
                    const Center(
                      child: FlatIcon(FlatIconAsset.party, size: 104),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '버킷리스트 $doneCount번째 달성',
                      textAlign: TextAlign.center,
                      style: AppText.captionStrong.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${item.title},\n해냈어요!',
                      textAlign: TextAlign.center,
                      style: AppText.title,
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 96,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          for (final photo in _photos)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(
                                  AppSizes.radiusTile,
                                ),
                                child: Image.file(
                                  File(photo.path),
                                  width: 96,
                                  height: 96,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          Material(
                            color: AppColors.grey100,
                            borderRadius: BorderRadius.circular(
                              AppSizes.radiusTile,
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(
                                AppSizes.radiusTile,
                              ),
                              onTap: _addPhotos,
                              child: const SizedBox(
                                width: 96,
                                height: 96,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  spacing: 4,
                                  children: [
                                    Icon(
                                      Icons.add_photo_alternate_outlined,
                                      color: AppColors.grey600,
                                    ),
                                    Text('사진', style: AppText.caption),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    PickerRow(
                      label: '언제',
                      value: KDate.full(_date),
                      onTap: _pickDate,
                      padding: EdgeInsets.zero,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        spacing: 8,
                        children: [
                          Text(
                            '같이 한 사람',
                            style: AppText.row.copyWith(
                              color: AppColors.grey600,
                            ),
                          ),
                          // 남는 폭 안에서만 얼굴을 보인다. 세 명까지만 얼굴, 나머지는 "외 N명"(큰 가족에서 넘침 방지).
                          Expanded(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              spacing: 6,
                              children: [
                                for (final member in people.take(3))
                                  Mascot(
                                    color: member.color,
                                    size: 28,
                                    semanticLabel: member.displayName,
                                  ),
                                if (people.length > 3)
                                  Flexible(
                                    child: Text(
                                      '외 ${people.length - 3}명',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppText.captionStrong.copyWith(
                                        color: AppColors.grey600,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    FilledField(
                      controller: _note,
                      hint: '한마디 남기기',
                      semanticLabel: '한마디',
                      maxLines: 3,
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
              BottomActionBar(
                children: [
                  PillButton(
                    label: '가족에게 자랑하기',
                    loading: saving,
                    onPressed: _save,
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
