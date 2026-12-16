import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/data/async_combine.dart';
import '../../../core/device/device_lock.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/util/date_format.dart';
import '../../../core/util/korean.dart';
import '../../../core/widgets/widgets.dart';
import '../../family/data/family_models.dart';
import '../../family/family_providers.dart';
import '../data/memo_models.dart';
import '../memo_providers.dart';
import 'memo_actions.dart';

/// 5-5, 5-6. 메모 보기. 잠긴 메모는 먼저 연다.
class MemoViewScreen extends ConsumerStatefulWidget {
  const MemoViewScreen({super.key, required this.memoId});

  final String memoId;

  @override
  ConsumerState<MemoViewScreen> createState() => _MemoViewScreenState();
}

class _MemoViewScreenState extends ConsumerState<MemoViewScreen> {
  /// 잠금을 푼 상태는 이 화면에 있는 동안만 유지한다.
  bool _unlocked = false;

  /// 지문이나 화면 잠금으로 확인한 뒤 연다([DeviceLock]). 창을 닫으면 잠긴 채로 둔다.
  Future<void> _unlock() async {
    final result = await ref.read(deviceLockProvider).unlock();
    if (!mounted) {
      return;
    }
    switch (result) {
      case UnlockResult.passed:
        setState(() => _unlocked = true);
      case UnlockResult.noLock:
        setState(() => _unlocked = true);
        showNoticeToast(context, '폰에 화면 잠금이 없어서 바로 열었어요. 화면 잠금을 켜 두면 더 안전해요');
      case UnlockResult.failed:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = combineAsync(
      ref.watch(currentFamilyProvider),
      ref.watch(memoProvider(widget.memoId)),
    );
    final memo = data.value?.$2;
    final open = memo != null && (!memo.locked || _unlocked);

    return Scaffold(
      appBar: AppHeader(
        title: memo?.category.label ?? '',
        actions: [
          if (open)
            TextLink(
              label: '고치기',
              bold: true,
              onPressed: () => context.push(Routes.memoEdit(memo.id)),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: AsyncBody(
        value: data,
        onRetry: () => ref.invalidate(memoProvider(widget.memoId)),
        builder: (value) {
          final (family, memo) = value;
          if (memo.locked && !_unlocked) {
            return _LockedBody(memo: memo, family: family, onUnlock: _unlock);
          }
          return _OpenBody(memo: memo, family: family);
        },
      ),
    );
  }
}

String audienceText(Memo memo, Family family) {
  if (memo.audienceIds.isEmpty) {
    return '가족 모두';
  }
  return family.members
      .where((member) => memo.audienceIds.contains(member.id))
      .map((member) => member.displayName)
      .join(', ');
}

class _LockedBody extends StatelessWidget {
  const _LockedBody({
    required this.memo,
    required this.family,
    required this.onUnlock,
  });

  final Memo memo;
  final Family family;
  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const FlatIcon(FlatIconAsset.lock, size: 88),
                  const SizedBox(height: 20),
                  Text(
                    memo.title,
                    style: AppText.title,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '잠가 둔 메모예요. 지문이나 화면 잠금으로 열어요.',
                    style: AppText.body.copyWith(color: AppColors.grey700),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    '볼 수 있는 사람: ${audienceText(memo, family)}',
                    style: AppText.label.copyWith(color: AppColors.grey600),
                  ),
                ],
              ),
            ),
          ),
        ),
        BottomActionBar(
          children: [
            PillButton(
              label: '메모 열기',
              leading: const Icon(Icons.fingerprint_rounded, size: 22),
              onPressed: onUnlock,
            ),
          ],
        ),
      ],
    );
  }
}

class _OpenBody extends StatelessWidget {
  const _OpenBody({required this.memo, required this.family});

  final Memo memo;
  final Family family;

  @override
  Widget build(BuildContext context) {
    final editor = family.memberById(memo.updatedById).displayName;
    final note = memo.note;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Text(memo.title, style: AppText.title),
        const SizedBox(height: 20),
        for (final field in memo.fields)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
            decoration: BoxDecoration(
              color: AppColors.grey50,
              borderRadius: BorderRadius.circular(AppSizes.radiusInput),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(field.label, style: AppText.caption),
                      SelectableText(field.value, style: AppText.heading),
                    ],
                  ),
                ),
                if (field.isPhone)
                  CircleIconButton(
                    icon: Icons.call_rounded,
                    label: '${field.value}에 전화',
                    background: AppColors.white,
                    onPressed: () => dialMemoField(context, field),
                  ),
                CircleIconButton(
                  icon: Icons.content_copy_rounded,
                  label: '${field.label} 복사',
                  background: AppColors.white,
                  onPressed: () => copyMemoField(context, field),
                ),
              ],
            ),
          ),
        if (note.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(note, style: AppText.body),
        ],
        const SizedBox(height: 28),
        Text(
          '${withJosa(editor, Josa.iGa)} ${KDate.monthDay(memo.updatedAt)}에 고쳤어요.',
          style: AppText.caption,
        ),
        if (memo.locked || memo.audienceIds.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            '볼 수 있는 사람: ${audienceText(memo, family)}',
            style: AppText.caption,
          ),
        ],
      ],
    );
  }
}
