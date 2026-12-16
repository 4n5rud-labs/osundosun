import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/data/async_combine.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/util/date_format.dart';
import '../../../core/widgets/widgets.dart';
import '../../family/data/family_models.dart';
import '../../family/family_providers.dart';
import '../calendar_providers.dart';
import '../data/calendar_models.dart';
import 'date_time_sheets.dart';

/// 3-3 가족 일정 추가, 3-4 일정 고치기. [eventId]가 있으면 고치기.
class EventFormScreen extends ConsumerWidget {
  const EventFormScreen({super.key, this.eventId, this.initialDate});

  final String? eventId;
  final DateTime? initialDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final family = ref.watch(currentFamilyProvider);
    final title = eventId == null ? '일정 추가' : '일정 고치기';

    if (eventId == null) {
      return Scaffold(
        appBar: AppHeader(title: title, leading: HeaderLeading.close),
        body: AsyncBody(
          value: family,
          builder: (family) => _EventForm(
            family: family,
            initialDate: initialDate ?? DateTime.now(),
          ),
        ),
      );
    }

    final data = combineAsync(ref.watch(eventProvider(eventId!)), family);
    return Scaffold(
      appBar: AppHeader(title: title, leading: HeaderLeading.close),
      body: AsyncBody(
        value: data,
        onRetry: () => ref.invalidate(eventProvider(eventId!)),
        builder: (data) => _EventForm(
          family: data.$2,
          editing: data.$1,
          initialDate: data.$1.start,
        ),
      ),
    );
  }
}

class _EventForm extends ConsumerStatefulWidget {
  const _EventForm({
    required this.family,
    required this.initialDate,
    this.editing,
  });

  final Family family;
  final DateTime initialDate;
  final CalendarEvent? editing;

  @override
  ConsumerState<_EventForm> createState() => _EventFormState();
}

class _EventFormState extends ConsumerState<_EventForm> with SavingGuard {
  late final _title = TextEditingController(text: widget.editing?.title);
  late final _location = TextEditingController(text: widget.editing?.location);
  late DateTime _start;
  DateTime? _end;
  late bool _allDay = widget.editing?.allDay ?? false;
  late RepeatRule _repeat = widget.editing?.repeat ?? RepeatRule.none;
  late Set<Reminder> _reminders = {
    ...?widget.editing?.reminders,
    if (widget.editing == null) Reminder.dayBefore,
  };
  late final Set<String> _attendees = widget.editing == null
      ? widget.family.members.map((m) => m.id).toSet()
      : widget.editing!.attendance.map((a) => a.memberId).toSet();
  String? _titleError;

  @override
  void initState() {
    super.initState();
    final editing = widget.editing;
    if (editing != null) {
      _start = editing.start;
      _end = editing.end;
    } else {
      final d = widget.initialDate;
      _start = DateTime(d.year, d.month, d.day, 18, 30);
      _end = _start.add(const Duration(hours: 2));
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDateSheet(context, initial: _start);
    if (picked == null) {
      return;
    }
    final d = picked.date;
    setState(() {
      final length = _end?.difference(_start);
      _start = DateTime(d.year, d.month, d.day, _start.hour, _start.minute);
      _end = length == null ? null : _start.add(length);
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimeSheet(
      context,
      start: _start,
      end: _end,
      allDay: _allDay,
    );
    if (picked == null) {
      return;
    }
    setState(() {
      _start = picked.start;
      _end = picked.end;
      _allDay = picked.allDay;
    });
  }

  Future<void> _pickRepeat() async {
    final picked = await showAppSheet<RepeatRule>(
      context,
      title: '반복',
      builder: (context) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          for (final rule in RepeatRule.values)
            SheetCheckRow(
              title: rule.label,
              selected: rule == _repeat,
              onTap: () => Navigator.of(context).pop(rule),
            ),
        ],
      ),
    );
    if (picked != null) {
      setState(() => _repeat = picked);
    }
  }

  Future<void> _pickReminders() async {
    final picked = await showAppSheet<Set<Reminder>>(
      context,
      title: '미리 알림',
      builder: (context) => _ReminderSheet(initial: _reminders),
    );
    if (picked != null) {
      setState(() => _reminders = picked);
    }
  }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty) {
      setState(() => _titleError = '일정 이름을 입력해 주세요');
      return;
    }
    await whileSaving(() async {
      final draft = EventDraft(
        title: _title.text.trim(),
        start: _start,
        end: _end,
        allDay: _allDay,
        location: _location.text.trim().isEmpty ? null : _location.text.trim(),
        repeat: _repeat,
        reminders: Reminder.values.where(_reminders.contains).toList(),
        attendeeIds: widget.family.members
            .map((m) => m.id)
            .where(_attendees.contains)
            .toList(),
      );
      final repository = ref.read(calendarRepositoryProvider);
      if (widget.editing == null) {
        await repository.create(draft);
      } else {
        await repository.update(widget.editing!.id, draft);
      }
      invalidateCalendar(ref);
      if (!mounted) {
        return;
      }
      showSuccessToast(
        context,
        widget.editing == null ? '일정을 올렸어요' : '일정을 고쳤어요',
      );
      context.pop();
    });
  }

  Future<void> _delete() async {
    final ok = await showConfirmDialog(
      context,
      title: '이 일정을 지울까요?',
      message: '가족 모두의 캘린더에서 사라져요.',
      confirmLabel: '지우기',
    );
    if (!ok || !mounted) {
      return;
    }
    await ref.read(calendarRepositoryProvider).delete(widget.editing!.id);
    invalidateCalendar(ref);
    if (!mounted) {
      return;
    }
    showSuccessToast(context, '일정을 지웠어요');
    // 고치기 화면과 상세 화면을 함께 닫는다.
    context
      ..pop()
      ..pop();
  }

  @override
  Widget build(BuildContext context) {
    final reminderText = _reminders.isEmpty
        ? '없음'
        : Reminder.values
              .where(_reminders.contains)
              .map((r) => r.label)
              .join(', ');

    return Column(
      children: [
        Expanded(
          child: ListView(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                child: UnderlineField(
                  label: '일정 이름',
                  controller: _title,
                  hint: '무슨 일정인가요?',
                  error: _titleError,
                  autofocus: widget.editing == null,
                  onChanged: (_) {
                    if (_titleError != null) {
                      setState(() => _titleError = null);
                    }
                  },
                ),
              ),
              PickerRow(
                label: '날짜',
                value: KDate.monthDayWeekday(_start),
                onTap: _pickDate,
              ),
              PickerRow(
                label: '시간',
                value: _allDay ? '하루 종일' : KDate.timeRange(_start, _end),
                onTap: _pickTime,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.formPadding,
                  vertical: 6,
                ),
                child: FilledField(
                  controller: _location,
                  hint: '장소 (선택)',
                  semanticLabel: '장소',
                ),
              ),
              PickerRow(label: '반복', value: _repeat.label, onTap: _pickRepeat),
              PickerRow(
                label: '미리 알림',
                value: reminderText,
                onTap: _pickReminders,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 10,
                  children: [
                    const FieldLabel('함께하는 사람'),
                    ChipWrap(
                      children: [
                        for (final member in widget.family.members)
                          SelectChip(
                            label: member.displayName,
                            selected: _attendees.contains(member.id),
                            onTap: () => setState(() {
                              if (!_attendees.remove(member.id)) {
                                _attendees.add(member.id);
                              }
                            }),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (widget.editing != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: TextLink(
                      label: '일정 지우기',
                      color: AppColors.danger,
                      onPressed: _delete,
                    ),
                  ),
                ),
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
}

class _ReminderSheet extends StatefulWidget {
  const _ReminderSheet({required this.initial});

  final Set<Reminder> initial;

  @override
  State<_ReminderSheet> createState() => _ReminderSheetState();
}

class _ReminderSheetState extends State<_ReminderSheet> {
  late final Set<Reminder> _selected = {...widget.initial};

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final reminder in Reminder.values)
          SheetCheckRow(
            title: reminder.label,
            selected: _selected.contains(reminder),
            onTap: () => setState(() {
              if (!_selected.remove(reminder)) {
                _selected.add(reminder);
              }
            }),
          ),
        BottomActionBar(
          children: [
            PillButton(
              label: '정하기',
              onPressed: () => Navigator.of(context).pop(_selected),
            ),
          ],
        ),
      ],
    );
  }
}
