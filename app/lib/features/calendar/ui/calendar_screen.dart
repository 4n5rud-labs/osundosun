import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/data/async_combine.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/util/date_format.dart';
import '../../../core/widgets/widgets.dart';
import '../../family/data/family_models.dart';
import '../../family/family_providers.dart';
import '../calendar_providers.dart';
import '../data/calendar_models.dart';
import 'month_grid.dart';

/// 3-1. 캘린더 탭. 사람별로 걸러 보고, 날짜를 누르면 아래에 그날 일정.
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

/// 걸러 보기: null이면 전체, ''이면 가족 일정만, 그 밖에는 구성원 id.
typedef _Filter = String?;

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  late DateTime _selected = KDate.dateOnly(DateTime.now());
  _Filter _filter;

  void _moveMonth(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta);
      _selected = _month;
    });
  }

  bool _passes(CalendarEvent event) {
    if (_filter == null) {
      return true;
    }
    if (_filter!.isEmpty) {
      return event.isFamily;
    }
    return event.ownerId == _filter ||
        event.attendance.any((a) => a.memberId == _filter);
  }

  @override
  Widget build(BuildContext context) {
    final ym = (year: _month.year, month: _month.month);
    final data = combineAsync(
      ref.watch(monthEventsProvider(ym)),
      ref.watch(currentFamilyProvider),
    );

    return Scaffold(
      appBar: TabHeader(
        title: Row(
          children: [
            Text('${_month.month}월'),
            if (_month.year != DateTime.now().year)
              Text(
                ' ${_month.year}',
                style: AppText.title.copyWith(color: AppColors.grey500),
              ),
            const SizedBox(width: 4),
            IconButton(
              tooltip: '이전 달',
              onPressed: () => _moveMonth(-1),
              icon: const Icon(Icons.chevron_left_rounded),
              color: AppColors.grey500,
            ),
            IconButton(
              tooltip: '다음 달',
              onPressed: () => _moveMonth(1),
              icon: const Icon(Icons.chevron_right_rounded),
              color: AppColors.grey500,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: '일정 추가',
            onPressed: () => context.push(Routes.eventAdd, extra: _selected),
            icon: const Icon(Icons.add_rounded, size: 28),
          ),
        ],
      ),
      body: AsyncBody(
        value: data,
        onRetry: () => ref.invalidate(monthEventsProvider(ym)),
        builder: (data) {
          final (events, family) = data;
          final visible = events.where(_passes).toList();
          final ofDay = visible
              .where((e) => KDate.sameDay(e.start, _selected))
              .toList();

          return ListView(
            children: [
              _FilterRow(
                family: family,
                filter: _filter,
                onChanged: (value) => setState(() => _filter = value),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: MonthGrid(
                  year: _month.year,
                  month: _month.month,
                  selected: _selected,
                  onSelect: (day) => setState(() => _selected = day),
                  dotsOf: (day) => visible
                      .where((e) => KDate.sameDay(e.start, day))
                      .map((e) => eventColor(e, family))
                      .toList(),
                ),
              ),
              const SectionBand(margin: EdgeInsets.only(top: 8)),
              SectionTitle(
                '${_selected.day}일 ${KDate.weekday(_selected)}',
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              ),
              if (ofDay.isEmpty)
                EmptyState(
                  icon: FlatIconAsset.calendar,
                  message: '이날은 일정이 없어요',
                  actionLabel: '일정 추가',
                  onAction: () =>
                      context.push(Routes.eventAdd, extra: _selected),
                  compact: true,
                )
              else
                for (final event in ofDay)
                  EventRow(event: event, family: family),
              const SizedBox(height: 16),
            ],
          );
        },
      ),
    );
  }
}

class _FilterRow extends StatelessWidget {
  const _FilterRow({
    required this.family,
    required this.filter,
    required this.onChanged,
  });

  final Family family;
  final _Filter filter;
  final ValueChanged<_Filter> onChanged;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        spacing: 6,
        children: [
          SelectChip(
            label: '전체',
            small: true,
            selected: filter == null,
            onTap: () => onChanged(null),
          ),
          SelectChip(
            label: '가족',
            small: true,
            dotColor: AppColors.familyEvent,
            selected: filter == '',
            onTap: () => onChanged(''),
          ),
          for (final member in family.members)
            SelectChip(
              label: member.displayName,
              small: true,
              dotColor: member.color.strong,
              selected: filter == member.id,
              onTap: () => onChanged(member.id),
            ),
        ],
      ),
    );
  }
}

/// 일정 한 줄: 왼쪽 색 막대, 제목과 누구 일정인지, 오른쪽 시간. 홈에서도 쓴다.
class EventRow extends StatelessWidget {
  const EventRow({
    super.key,
    required this.event,
    required this.family,
    this.showOwner = true,
    this.horizontalPadding = 20,
  });

  final CalendarEvent event;
  final Family family;
  final bool showOwner;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    final going = event.attendance
        .where(
          (a) => a.state == AttendState.going || a.state == AttendState.late,
        )
        .length;
    final owner = eventOwnerLabel(event, family);
    final sub = event.isFamily && going > 0 ? '$owner, $going명 참석' : owner;

    return InkWell(
      onTap: event.busyOnly
          ? null
          : () => context.push(Routes.eventDetail(event.id)),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: 10,
        ),
        child: Row(
          spacing: 12,
          children: [
            Container(
              width: 4,
              height: showOwner ? 36 : 26,
              decoration: BoxDecoration(
                color: eventColor(event, family),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Row(
                    spacing: 6,
                    children: [
                      Flexible(
                        child: Text(
                          event.title,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.rowTitle,
                        ),
                      ),
                      if (event.hasWishlist)
                        Text(
                          '위시리스트',
                          style: AppText.small.copyWith(
                            color: AppColors.grey500,
                          ),
                        ),
                    ],
                  ),
                  if (showOwner) Text(sub, style: AppText.caption),
                ],
              ),
            ),
            Text(
              event.allDay ? '하루 종일' : KDate.time(event.start),
              style: AppText.caption,
            ),
          ],
        ),
      ),
    );
  }
}
