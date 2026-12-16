import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/data/async_combine.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/widgets/widgets.dart';
import '../../family/data/family_models.dart';
import '../../family/family_providers.dart';
import '../data/memo_models.dart';
import '../memo_providers.dart';

/// 5-7. 메모 쓰기와 고치기. [memoId]가 있으면 고치기.
class MemoEditScreen extends ConsumerWidget {
  const MemoEditScreen({super.key, this.memoId});

  final String? memoId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = memoId;
    final family = ref.watch(currentFamilyProvider);
    final AsyncValue<(Family, Memo?)> data = id == null
        ? family.whenData((family) => (family, null))
        : combineAsync(family, ref.watch(memoProvider(id)));

    return Scaffold(
      appBar: AppHeader(
        title: id == null ? '메모 쓰기' : '메모 고치기',
        leading: HeaderLeading.close,
      ),
      body: AsyncBody(
        value: data,
        builder: (value) => _MemoForm(family: value.$1, memo: value.$2),
      ),
    );
  }
}

class _MemoForm extends ConsumerStatefulWidget {
  const _MemoForm({required this.family, this.memo});

  final Family family;
  final Memo? memo;

  @override
  ConsumerState<_MemoForm> createState() => _MemoFormState();
}

class _MemoFormState extends ConsumerState<_MemoForm> with SavingGuard {
  late final _title = TextEditingController(text: widget.memo?.title);
  late final _content = TextEditingController(text: widget.memo?.content);
  late MemoCategory _category = widget.memo?.category ?? MemoCategory.home;
  late bool _locked = widget.memo?.locked ?? false;
  late Set<String> _audience = {...?widget.memo?.audienceIds};
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _content.dispose();
    super.dispose();
  }

  String get _audienceLabel {
    if (_audience.isEmpty) {
      return '가족 모두';
    }
    return widget.family.members
        .where((member) => _audience.contains(member.id))
        .map((member) => member.displayName)
        .join(', ');
  }

  Future<void> _pickAudience() async {
    final picked = await showAppSheet<Set<String>>(
      context,
      title: '볼 수 있는 사람',
      builder: (context) =>
          _AudienceSheet(family: widget.family, initial: _audience),
    );
    if (picked != null) {
      setState(() => _audience = picked);
    }
  }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty) {
      setState(() => _error = '제목을 입력해 주세요');
      return;
    }
    await whileSaving(() async {
      final draft = MemoDraft(
        category: _category,
        title: _title.text.trim(),
        content: _content.text.trim(),
        locked: _locked,
        audienceIds: _audience.toList(),
      );
      final repository = ref.read(memoRepositoryProvider);
      final memo = widget.memo;
      if (memo == null) {
        await repository.add(draft);
      } else {
        await repository.update(memo.id, draft);
      }
      invalidateMemos(ref);
      if (!mounted) {
        return;
      }
      showSuccessToast(context, memo == null ? '메모를 올렸어요' : '메모를 고쳤어요');
      context.pop();
    });
  }

  Future<void> _delete() async {
    final memo = widget.memo!;
    final ok = await showConfirmDialog(
      context,
      title: '메모를 지울까요?',
      message: '가족 모두의 메모 보드에서 사라지고 되돌릴 수 없어요.',
      confirmLabel: '지우기',
    );
    if (!ok) {
      return;
    }
    await ref.read(memoRepositoryProvider).delete(memo.id);
    invalidateMemos(ref);
    if (!mounted) {
      return;
    }
    showSuccessToast(context, '메모를 지웠어요');
    // 고치기 화면과 보기 화면을 함께 닫고 메모 보드로 돌아간다.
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
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.formPadding,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 8),
                    const FieldLabel('어떤 메모'),
                    const SizedBox(height: 10),
                    ChipWrap(
                      children: [
                        for (final category in MemoCategory.values)
                          SelectChip(
                            label: category.label,
                            small: true,
                            selected: category == _category,
                            onTap: () => setState(() => _category = category),
                          ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    UnderlineField(
                      label: '제목',
                      controller: _title,
                      hint: '본가 와이파이',
                      error: _error,
                      autofocus: widget.memo == null,
                      onChanged: (_) => setState(() => _error = null),
                    ),
                    const SizedBox(height: 24),
                    FilledField(
                      label: '내용',
                      controller: _content,
                      hint: '비밀번호: 1234\n한 줄에 하나씩 쓰면 따로 복사할 수 있어요',
                      maxLines: 6,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SwitchRow(
                title: '잠가 두기',
                subtitle: '열 때 지문이나 화면 잠금을 물어봐요',
                value: _locked,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.formPadding,
                ),
                onChanged: (on) => setState(() => _locked = on),
              ),
              PickerRow(
                label: '볼 수 있는 사람',
                value: _audienceLabel,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.formPadding,
                ),
                onTap: _pickAudience,
              ),
              if (widget.memo != null) ...[
                const SizedBox(height: 24),
                Center(
                  child: TextLink(
                    label: '메모 지우기',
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
              label: widget.memo == null ? '올리기' : '저장하기',
              loading: saving,
              onPressed: _save,
            ),
          ],
        ),
      ],
    );
  }
}

/// 5-8. 볼 수 있는 사람 고르기. 나는 늘 포함된다. 빈 집합은 가족 모두.
class _AudienceSheet extends StatefulWidget {
  const _AudienceSheet({required this.family, required this.initial});

  final Family family;
  final Set<String> initial;

  @override
  State<_AudienceSheet> createState() => _AudienceSheetState();
}

class _AudienceSheetState extends State<_AudienceSheet> {
  late final Set<String> _picked = widget.initial.isEmpty
      ? widget.family.members.map((member) => member.id).toSet()
      : {...widget.initial, widget.family.me.id};

  void _toggle(Member member) {
    if (member.isMe) {
      return;
    }
    setState(() {
      if (!_picked.remove(member.id)) {
        _picked.add(member.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final everyone = _picked.length == widget.family.members.length;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final member in widget.family.members)
          SheetCheckRow(
            title: member.displayName,
            subtitle: member.isMe ? '나는 늘 볼 수 있어요' : null,
            selected: _picked.contains(member.id),
            leading: Mascot(color: member.color, size: AppSizes.mascotSm),
            onTap: () => _toggle(member),
          ),
        BottomActionBar(
          children: [
            PillButton(
              label: everyone ? '가족 모두 보기' : '${_picked.length}명만 보기',
              onPressed: () =>
                  Navigator.of(context).pop(everyone ? <String>{} : _picked),
            ),
          ],
        ),
      ],
    );
  }
}
