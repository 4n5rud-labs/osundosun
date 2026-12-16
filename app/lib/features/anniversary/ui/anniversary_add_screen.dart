import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/data/async_combine.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../calendar/ui/date_time_sheets.dart';
import '../../family/data/family_models.dart';
import '../../family/family_providers.dart';
import '../anniversary_providers.dart';
import '../data/anniversary_models.dart';

/// 3-9. 기념일 추가. [anniversaryId]가 있으면 고치기(3-9b)이고 아래에 지우기가 있다.
class AnniversaryAddScreen extends ConsumerWidget {
  const AnniversaryAddScreen({super.key, this.anniversaryId});

  final String? anniversaryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = anniversaryId;
    if (id == null) {
      return Scaffold(
        appBar: const AppHeader(title: '기념일 추가', leading: HeaderLeading.close),
        body: AsyncBody(
          value: ref.watch(currentFamilyProvider),
          builder: (family) => _Form(family: family),
        ),
      );
    }
    return Scaffold(
      appBar: const AppHeader(title: '기념일 고치기', leading: HeaderLeading.close),
      body: AsyncBody(
        value: combineAsync(
          ref.watch(currentFamilyProvider),
          ref.watch(anniversaryProvider(id)),
        ),
        onRetry: () => ref.invalidate(anniversaryProvider(id)),
        builder: (data) => _Form(family: data.$1, initial: data.$2),
      ),
    );
  }
}

class _Form extends ConsumerStatefulWidget {
  const _Form({required this.family, this.initial});

  final Family family;
  final Anniversary? initial;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> with SavingGuard {
  late final _title = TextEditingController(text: widget.initial?.title);
  late AnniversaryKind _kind = widget.initial?.kind ?? AnniversaryKind.birthday;
  late final Set<String> _members = {...?widget.initial?.memberIds};
  late DateTime _date = _initialDate();
  late CalendarKind _calendarKind = widget.initial?.lunar ?? false
      ? CalendarKind.lunar
      : CalendarKind.solar;
  late int? _startYear = widget.initial?.startYear;
  String? _error;

  DateTime _initialDate() {
    final initial = widget.initial;
    if (initial == null) {
      return DateTime.now();
    }
    return DateTime(DateTime.now().year, initial.month, initial.day);
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDateSheet(
      context,
      initial: _date,
      initialKind: _calendarKind,
    );
    if (picked != null) {
      setState(() {
        _date = picked.date;
        _calendarKind = picked.kind;
      });
    }
  }

  Future<void> _pickStartYear() async {
    final now = DateTime.now().year;
    final picked = await showAppSheet<int>(
      context,
      title: '처음 시작한 해',
      builder: (context) => SizedBox(
        height: 360,
        child: ListView(
          children: [
            SheetCheckRow(
              title: '모르거나 없어요',
              selected: _startYear == null,
              onTap: () => Navigator.of(context).pop(0),
            ),
            for (var year = now; year >= now - 80; year--)
              SheetCheckRow(
                title: '$year년',
                selected: _startYear == year,
                onTap: () => Navigator.of(context).pop(year),
              ),
          ],
        ),
      ),
    );
    if (picked == null) {
      return;
    }
    // 0은 "모르거나 없어요"
    setState(() => _startYear = picked == 0 ? null : picked);
  }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty) {
      setState(() => _error = '어떤 날인지 입력해 주세요');
      return;
    }
    await whileSaving(() async {
      final draft = AnniversaryDraft(
        title: _title.text.trim(),
        kind: _kind,
        memberIds: _members.toList(),
        month: _date.month,
        day: _date.day,
        lunar: _calendarKind == CalendarKind.lunar,
        startYear: _startYear,
      );
      final repository = ref.read(anniversaryRepositoryProvider);
      final initial = widget.initial;
      if (initial == null) {
        await repository.add(draft);
      } else {
        await repository.update(initial.id, draft);
        ref.invalidate(anniversaryProvider(initial.id));
      }
      ref.invalidate(upcomingAnniversariesProvider);
      if (!mounted) {
        return;
      }
      showSuccessToast(context, initial == null ? '기념일을 올렸어요' : '기념일을 고쳤어요');
      context.pop();
    });
  }

  Future<void> _delete() async {
    final initial = widget.initial!;
    final ok = await showConfirmDialog(
      context,
      title: '${initial.title}을 지울까요?',
      message: '가족 모두의 기념일에서 사라지고 미리 알림도 오지 않아요.',
      confirmLabel: '지우기',
    );
    if (!ok) {
      return;
    }
    await ref.read(anniversaryRepositoryProvider).delete(initial.id);
    ref.invalidate(upcomingAnniversariesProvider);
    if (!mounted) {
      return;
    }
    showSuccessToast(context, '기념일을 지웠어요');
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now().year;
    final yearText = _startYear == null
        ? '정하지 않음'
        : '$_startYear년, ${now - _startYear!}주년';
    final dateText =
        '${_calendarKind == CalendarKind.lunar ? '음력 ' : ''}${_date.month}월 ${_date.day}일';

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 16),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                child: UnderlineField(
                  label: '어떤 날인가요?',
                  controller: _title,
                  hint: '부모님 결혼기념일',
                  error: _error,
                  autofocus: widget.initial == null,
                  onChanged: (_) => setState(() => _error = null),
                ),
              ),
              _block(
                '종류',
                ChipWrap(
                  children: [
                    for (final kind in AnniversaryKind.values)
                      SelectChip(
                        label: kind.label,
                        selected: kind == _kind,
                        onTap: () => setState(() => _kind = kind),
                      ),
                  ],
                ),
              ),
              _block(
                '누구의 날',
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
                        selected: _members.contains(member.id),
                        onTap: () => setState(() {
                          if (!_members.remove(member.id)) {
                            _members.add(member.id);
                          }
                        }),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              PickerRow(label: '날짜', value: dateText, onTap: _pickDate),
              PickerRow(
                label: '처음 시작한 해',
                value: yearText,
                onTap: _pickStartYear,
              ),
              if (widget.initial case final initial?) ...[
                const SizedBox(height: 24),
                if (initial.wishOwnerId != null)
                  Center(
                    child: TextLink(
                      label: '위시리스트 보기',
                      onPressed: () => context.push(
                        Routes.wishlist,
                        extra: initial.wishOwnerId,
                      ),
                    ),
                  ),
                Center(
                  child: TextLink(
                    label: '기념일 지우기',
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
            PillButton(label: '저장하기', loading: saving, onPressed: _save),
          ],
        ),
      ],
    );
  }

  Widget _block(String label, Widget child) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [FieldLabel(label), child],
      ),
    );
  }
}
