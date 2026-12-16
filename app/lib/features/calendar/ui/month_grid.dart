import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/util/date_format.dart';

/// 일요일부터 시작하는 달력 격자. 캘린더 탭과 날짜 고르기 시트가 같이 쓴다.
class MonthGrid extends StatelessWidget {
  const MonthGrid({
    super.key,
    required this.year,
    required this.month,
    required this.selected,
    required this.onSelect,
    this.dotsOf,
    this.cellHeight = 48,
  });

  final int year;
  final int month;
  final DateTime? selected;
  final ValueChanged<DateTime> onSelect;

  /// 날짜 아래에 찍을 점 색들. 최대 3개까지 그린다.
  final List<Color> Function(DateTime day)? dotsOf;
  final double cellHeight;

  static const _weekdays = ['일', '월', '화', '수', '목', '금', '토'];

  @override
  Widget build(BuildContext context) {
    final first = DateTime(year, month);
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final leading = first.weekday % 7; // 일요일이면 0
    final today = DateTime.now();
    final cells = leading + daysInMonth;
    final rows = (cells / 7).ceil();

    return Column(
      children: [
        Row(
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      _weekdays[i],
                      style: AppText.small.copyWith(
                        color: i == 0 ? AppColors.danger : AppColors.grey500,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        for (var row = 0; row < rows; row++)
          Row(
            children: [
              for (var col = 0; col < 7; col++)
                Expanded(child: _cell(row * 7 + col - leading + 1, today)),
            ],
          ),
      ],
    );
  }

  Widget _cell(int day, DateTime today) {
    final daysInMonth = DateTime(year, month + 1, 0).day;
    if (day < 1 || day > daysInMonth) {
      return SizedBox(height: cellHeight);
    }

    final date = DateTime(year, month, day);
    final isSelected = selected != null && KDate.sameDay(date, selected!);
    final isToday = KDate.sameDay(date, today);
    final isSunday = date.weekday == DateTime.sunday;
    final dots = (dotsOf?.call(date) ?? const <Color>[]).take(3).toList();

    final Color textColor;
    if (isSelected) {
      textColor = AppColors.white;
    } else if (isSunday) {
      textColor = AppColors.danger;
    } else {
      textColor = AppColors.grey900;
    }

    return Semantics(
      button: true,
      selected: isSelected,
      label:
          '${KDate.monthDayWeekday(date)}${dots.isEmpty ? '' : ', 일정 ${dots.length}개'}',
      excludeSemantics: true,
      child: InkResponse(
        onTap: () => onSelect(date),
        radius: 22,
        child: SizedBox(
          height: cellHeight,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 3,
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.grey900 : null,
                  shape: BoxShape.circle,
                  border: isToday && !isSelected
                      ? Border.all(color: AppColors.primary, width: 1.5)
                      : null,
                ),
                child: Text(
                  '$day',
                  style: AppText.label.copyWith(
                    color: textColor,
                    fontWeight: isSelected || isToday
                        ? FontWeight.w700
                        : FontWeight.w400,
                  ),
                ),
              ),
              SizedBox(
                height: 5,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 2,
                  children: [
                    for (final color in dots)
                      Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
