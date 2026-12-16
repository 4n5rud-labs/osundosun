import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/model/mascot_color.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../../family/family_providers.dart';
import '../data/status_models.dart';
import '../status_providers.dart';

/// 2-2. 내 상태 바꾸기. 묶음마다 하나씩, 여러 묶음을 함께 고른다.
class StatusPickerScreen extends ConsumerStatefulWidget {
  const StatusPickerScreen({super.key});

  @override
  ConsumerState<StatusPickerScreen> createState() => _StatusPickerScreenState();
}

class _StatusPickerScreenState extends ConsumerState<StatusPickerScreen>
    with SavingGuard {
  final Map<StatusGroup, StatusOption?> _selected = {};
  final _note = TextEditingController();
  StatusDuration _duration = StatusDuration.today;
  bool _initialized = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _initFrom(MemberStatus mine) {
    if (_initialized) {
      return;
    }
    _initialized = true;
    for (final option in mine.options) {
      _selected[option.group] = option;
    }
    _note.text = mine.note ?? '';
    _duration = mine.duration;
  }

  void _toggle(StatusOption option) {
    setState(() {
      if (_selected[option.group] == option) {
        _selected[option.group] = null;
      } else {
        _selected[option.group] = option;
      }
    });
  }

  List<StatusOption> get _chosen => StatusGroup.values
      .map((group) => _selected[group])
      .whereType<StatusOption>()
      .toList();

  Future<void> _save() async {
    await whileSaving(() async {
      await ref
          .read(statusRepositoryProvider)
          .updateMyStatus(
            options: _chosen,
            duration: _duration,
            note: _note.text,
          );
      ref.invalidate(familyStatusesProvider);
      if (!mounted) {
        return;
      }
      showSuccessToast(context, '가족에게 알렸어요');
      context.pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    final statuses = ref.watch(familyStatusesProvider);
    final family = ref.watch(currentFamilyProvider);
    final myColor = family.value?.me.color ?? MascotColor.mint;

    return Scaffold(
      appBar: const AppHeader(title: '내 상태', leading: HeaderLeading.close),
      body: AsyncBody(
        value: statuses,
        onRetry: () => ref.invalidate(familyStatusesProvider),
        builder: (list) {
          _initFrom(list.first);
          final summary = _chosen.map((option) => option.label).join(', ');

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 16),
                  children: [
                    SoftPanel(
                      margin: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                      radius: AppSizes.radiusPanel,
                      child: Row(
                        spacing: 14,
                        children: [
                          Mascot(
                            color: myColor,
                            size: AppSizes.mascotMd,
                            pose: MascotPose.basic,
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 4,
                              children: [
                                Text(
                                  summary.isEmpty ? '상태를 골라 주세요' : summary,
                                  style: AppText.rowTitle,
                                ),
                                TextField(
                                  controller: _note,
                                  style: AppText.row,
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    hintText: '한마디 (선택)',
                                    contentPadding: EdgeInsets.zero,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    for (final group in StatusGroup.values)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 10,
                          children: [
                            FieldLabel(group.label),
                            ChipWrap(
                              children: [
                                for (final option in StatusOption.of(group))
                                  _StatusChip(
                                    option: option,
                                    selected: _selected[group] == option,
                                    onTap: () => _toggle(option),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 10,
                  children: [
                    const Text('언제까지', style: AppText.label),
                    Segmented<StatusDuration>(
                      options: StatusDuration.values,
                      selected: _duration,
                      labelOf: (duration) => duration.label,
                      onChanged: (duration) =>
                          setState(() => _duration = duration),
                    ),
                  ],
                ),
              ),
              BottomActionBar(
                horizontalPadding: AppSizes.pagePadding,
                children: [
                  PillButton(
                    label: '가족에게 알리기',
                    loading: saving,
                    onPressed: _chosen.isEmpty ? null : _save,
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

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final StatusOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (background, ink) = switch (option.group) {
      StatusGroup.activity => (AppColors.primaryWeak, AppColors.primaryPressed),
      StatusGroup.mood => (AppColors.moodWeak, AppColors.moodInk),
      StatusGroup.contact => (AppColors.contactWeak, AppColors.contactInk),
    };

    return SelectChip(
      label: option.label,
      selected: selected,
      onTap: onTap,
      selectedBackground: background,
      selectedForeground: ink,
      leading: Icon(
        option.icon,
        size: 16,
        color: selected ? ink : AppColors.grey600,
      ),
    );
  }
}
