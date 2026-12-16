import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/util/date_format.dart';
import '../../../core/widgets/widgets.dart';
import 'month_grid.dart';

enum CalendarKind { solar, lunar }

class PickedDate {
  const PickedDate(this.date, this.kind);

  final DateTime date;
  final CalendarKind kind;
}

/// 3-5. 날짜 고르기 시트. 일정, 기념일, 투표 마감, 내 생일에서 같이 쓴다.
///
/// 음력을 고르면 날짜 숫자는 음력 날짜로 저장하고, 양력 변환은 서버가 해마다 해 준다.
Future<PickedDate?> showDateSheet(
  BuildContext context, {
  required DateTime initial,
  bool allowLunar = true,
  CalendarKind initialKind = CalendarKind.solar,
  String title = '날짜',
}) {
  return showAppSheet<PickedDate>(
    context,
    title: title,
    builder: (context) => _DateSheetBody(
      initial: initial,
      allowLunar: allowLunar,
      initialKind: initialKind,
    ),
  );
}

class _DateSheetBody extends StatefulWidget {
  const _DateSheetBody({
    required this.initial,
    required this.allowLunar,
    required this.initialKind,
  });

  final DateTime initial;
  final bool allowLunar;
  final CalendarKind initialKind;

  @override
  State<_DateSheetBody> createState() => _DateSheetBodyState();
}

class _DateSheetBodyState extends State<_DateSheetBody> {
  late DateTime _month = DateTime(widget.initial.year, widget.initial.month);
  late DateTime _selected = KDate.dateOnly(widget.initial);
  late CalendarKind _kind = widget.initialKind;

  @override
  Widget build(BuildContext context) {
    final label = _kind == CalendarKind.lunar
        ? '음력 ${KDate.monthDay(_selected)}'
        : KDate.monthDayWeekday(_selected);

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                IconButton(
                  tooltip: '이전 달',
                  onPressed: () => setState(
                    () => _month = DateTime(_month.year, _month.month - 1),
                  ),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Expanded(
                  child: Text(
                    '${_month.year}년 ${_month.month}월',
                    textAlign: TextAlign.center,
                    style: AppText.bodyStrong,
                  ),
                ),
                IconButton(
                  tooltip: '다음 달',
                  onPressed: () => setState(
                    () => _month = DateTime(_month.year, _month.month + 1),
                  ),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: MonthGrid(
              year: _month.year,
              month: _month.month,
              selected: _selected,
              cellHeight: 44,
              onSelect: (day) => setState(() => _selected = day),
            ),
          ),
          if (widget.allowLunar)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
              child: Segmented<CalendarKind>(
                options: CalendarKind.values,
                selected: _kind,
                labelOf: (kind) => kind == CalendarKind.solar ? '양력' : '음력',
                onChanged: (kind) => setState(() => _kind = kind),
              ),
            ),
          BottomActionBar(
            children: [
              PillButton(
                label: '$label로 정하기',
                onPressed: () =>
                    Navigator.of(context).pop(PickedDate(_selected, _kind)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class PickedTime {
  const PickedTime({required this.start, this.end, this.allDay = false});

  final DateTime start;
  final DateTime? end;
  final bool allDay;
}

enum _TimeTab { start, end, allDay }

/// 3-6. 시간 고르기 시트. 시작, 끝, 하루 종일.
Future<PickedTime?> showTimeSheet(
  BuildContext context, {
  required DateTime start,
  DateTime? end,
  bool allDay = false,
}) {
  return showAppSheet<PickedTime>(
    context,
    title: '시간',
    builder: (context) =>
        _TimeSheetBody(start: start, end: end, allDay: allDay),
  );
}

class _TimeSheetBody extends StatefulWidget {
  const _TimeSheetBody({required this.start, this.end, required this.allDay});

  final DateTime start;
  final DateTime? end;
  final bool allDay;

  @override
  State<_TimeSheetBody> createState() => _TimeSheetBodyState();
}

class _TimeSheetBodyState extends State<_TimeSheetBody> {
  late DateTime _start = widget.start;
  late DateTime _end = widget.end ?? widget.start.add(const Duration(hours: 1));
  late _TimeTab _tab = widget.allDay ? _TimeTab.allDay : _TimeTab.start;

  @override
  Widget build(BuildContext context) {
    final editing = _tab == _TimeTab.end ? _end : _start;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSizes.formPadding),
          child: Row(
            spacing: 8,
            children: [
              SelectChip(
                label: '시작 ${KDate.time(_start)}',
                selected: _tab == _TimeTab.start,
                onTap: () => setState(() => _tab = _TimeTab.start),
              ),
              SelectChip(
                label: '끝 ${KDate.time(_end)}',
                selected: _tab == _TimeTab.end,
                onTap: () => setState(() => _tab = _TimeTab.end),
              ),
              SelectChip(
                label: '하루 종일',
                selected: _tab == _TimeTab.allDay,
                onTap: () => setState(() => _tab = _TimeTab.allDay),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 200,
          child: _tab == _TimeTab.allDay
              ? Center(
                  child: Text(
                    '시간 없이 그날 하루로 넣어요',
                    style: AppText.row.copyWith(color: AppColors.grey600),
                  ),
                )
              : CupertinoDatePicker(
                  key: ValueKey(_tab),
                  mode: CupertinoDatePickerMode.time,
                  minuteInterval: 10,
                  initialDateTime: _roundTo10(editing),
                  onDateTimeChanged: (value) => setState(() {
                    if (_tab == _TimeTab.end) {
                      _end = value;
                    } else {
                      final length = _end.difference(_start);
                      _start = value;
                      _end = value.add(length);
                    }
                  }),
                ),
        ),
        BottomActionBar(
          children: [
            PillButton(
              label: '정하기',
              onPressed: () => Navigator.of(context).pop(
                PickedTime(
                  start: _start,
                  end: _tab == _TimeTab.allDay ? null : _end,
                  allDay: _tab == _TimeTab.allDay,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  static DateTime _roundTo10(DateTime d) =>
      DateTime(d.year, d.month, d.day, d.hour, d.minute - d.minute % 10);
}
