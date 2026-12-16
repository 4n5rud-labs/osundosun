import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/data/async_combine.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/util/date_format.dart';
import '../../../core/widgets/widgets.dart';
import '../../family/data/family_models.dart';
import '../../family/family_providers.dart';
import '../data/memo_models.dart';
import '../memo_providers.dart';
import 'memo_actions.dart';

/// 5-4. 가족 메모 보드.
class MemoBoardScreen extends ConsumerStatefulWidget {
  const MemoBoardScreen({super.key});

  @override
  ConsumerState<MemoBoardScreen> createState() => _MemoBoardScreenState();
}

class _MemoBoardScreenState extends ConsumerState<MemoBoardScreen> {
  MemoCategory? _category;
  String _query = '';

  bool _matches(Memo memo) {
    if (_category != null && memo.category != _category) {
      return false;
    }
    if (_query.isEmpty) {
      return true;
    }
    // 잠긴 메모는 제목으로만 찾는다.
    final haystack = memo.locked
        ? memo.title
        : '${memo.title}\n${memo.content}';
    return haystack.contains(_query);
  }

  @override
  Widget build(BuildContext context) {
    final data = combineAsync(
      ref.watch(currentFamilyProvider),
      ref.watch(memosProvider),
    );

    return Scaffold(
      appBar: AppHeader(
        title: '가족 메모',
        actions: [
          CircleIconButton(
            icon: Icons.add_rounded,
            label: '메모 쓰기',
            background: Colors.transparent,
            foreground: AppColors.grey900,
            onPressed: () => context.push(Routes.memoNew),
          ),
        ],
      ),
      body: AsyncBody(
        value: data,
        onRetry: () => ref.invalidate(memosProvider),
        builder: (value) {
          final (family, memos) = value;
          final shown = memos.where(_matches).toList();
          return ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: FilledField(
                  hint: '비밀번호, 병원, 보험 찾기',
                  semanticLabel: '메모 찾기',
                  onChanged: (text) => setState(() => _query = text.trim()),
                  trailing: const Icon(
                    Icons.search_rounded,
                    color: AppColors.grey500,
                  ),
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  spacing: 8,
                  children: [
                    SelectChip(
                      label: '전체',
                      small: true,
                      selected: _category == null,
                      onTap: () => setState(() => _category = null),
                    ),
                    for (final category in MemoCategory.values)
                      SelectChip(
                        label: category.label,
                        small: true,
                        selected: category == _category,
                        onTap: () => setState(() => _category = category),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              if (shown.isEmpty)
                EmptyState(
                  icon: FlatIconAsset.memo,
                  message: _query.isEmpty ? '아직 메모가 없어요' : '찾는 메모가 없어요',
                  actionLabel: _query.isEmpty ? '메모 쓰기' : null,
                  onAction: () => context.push(Routes.memoNew),
                  compact: true,
                ),
              for (final memo in shown) _MemoRow(memo: memo, family: family),
            ],
          );
        },
      ),
    );
  }
}

class _MemoRow extends StatelessWidget {
  const _MemoRow({required this.memo, required this.family});

  final Memo memo;
  final Family family;

  @override
  Widget build(BuildContext context) {
    final editor = family.memberById(memo.updatedById).displayName;
    final copy = memo.singleCopy;
    final phone = memo.phone;

    return InkWell(
      onTap: () => context.push(Routes.memoView(memo.id)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.rowTwoLine),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 12, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(memo.title, style: AppText.rowTitle),
                    Text(
                      '${memo.category.label}, $editor, ${KDate.monthDay(memo.updatedAt)}',
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
              if (memo.locked)
                CircleIconButton(
                  icon: Icons.lock_rounded,
                  label: '잠긴 메모 열기',
                  onPressed: () => context.push(Routes.memoView(memo.id)),
                )
              else ...[
                if (phone != null)
                  CircleIconButton(
                    icon: Icons.call_rounded,
                    label: '${memo.title}에 전화',
                    onPressed: () => dialMemoField(context, phone),
                  ),
                if (copy != null && phone == null)
                  CircleIconButton(
                    icon: Icons.content_copy_rounded,
                    label: '${copy.label} 복사',
                    onPressed: () => copyMemoField(context, copy),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
