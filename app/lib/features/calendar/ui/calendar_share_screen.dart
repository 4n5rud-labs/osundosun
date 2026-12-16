import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/widgets.dart';
import '../calendar_providers.dart';
import '../data/calendar_models.dart';

/// 3-7. 내 일정 공유: 어떤 캘린더를, 어디까지 보여줄지.
class CalendarShareScreen extends ConsumerWidget {
  const CalendarShareScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(calendarShareProvider);

    return Scaffold(
      appBar: const AppHeader(title: '내 일정 공유'),
      body: AsyncBody(
        value: settings,
        onRetry: () => ref.invalidate(calendarShareProvider),
        builder: (settings) => _ShareForm(initial: settings),
      ),
    );
  }
}

class _ShareForm extends ConsumerStatefulWidget {
  const _ShareForm({required this.initial});

  final CalendarShareSettings initial;

  @override
  ConsumerState<_ShareForm> createState() => _ShareFormState();
}

class _ShareFormState extends ConsumerState<_ShareForm> with SavingGuard {
  late List<LinkedCalendar> _calendars = widget.initial.calendars;
  late ShareVisibility _visibility = widget.initial.visibility;

  Future<void> _save() async {
    await whileSaving(() async {
      await ref
          .read(calendarRepositoryProvider)
          .saveShareSettings(
            CalendarShareSettings(
              calendars: _calendars,
              visibility: _visibility,
            ),
          );
      ref.invalidate(calendarShareProvider);
      if (!mounted) {
        return;
      }
      showSuccessToast(context, '공유 설정을 저장했어요');
      context.pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 8, 20, 4),
                child: FieldLabel('가족에게 보여줄 캘린더'),
              ),
              for (final calendar in _calendars)
                SwitchRow(
                  title: calendar.name,
                  subtitle: calendar.source,
                  value: calendar.shared,
                  onChanged: (value) => setState(() {
                    _calendars = _calendars
                        .map(
                          (c) => c.id == calendar.id ? c.withShared(value) : c,
                        )
                        .toList();
                  }),
                ),
              const SectionBand(),
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 16, 20, 4),
                child: FieldLabel('가족에게 보이는 모습'),
              ),
              for (final option in ShareVisibility.values)
                SheetCheckRow(
                  title: option.label,
                  subtitle: option.example,
                  selected: option == _visibility,
                  onTap: () => setState(() => _visibility = option),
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
