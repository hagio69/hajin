import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

import '../models/schedule.dart';
import '../state/schedule_store.dart';
import '../theme.dart';
import '../widgets/schedule_tile.dart';

class CalendarTab extends StatefulWidget {
  const CalendarTab({super.key, required this.selectedDay, required this.onSelect});

  final DateTime selectedDay;
  final ValueChanged<DateTime> onSelect;

  @override
  State<CalendarTab> createState() => _CalendarTabState();
}

class _CalendarTabState extends State<CalendarTab> {
  late DateTime _focusedDay = widget.selectedDay;
  CalendarFormat _format = CalendarFormat.month;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ScheduleStore>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final selected = widget.selectedDay;
    final items = store.occurrencesOn(selected);
    final doneCount = items.where((o) => o.isDone).length;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
            child: Row(
              children: [
                ShaderMask(
                  shaderCallback: (r) => kBrandGradient.createShader(r),
                  child: const Text(
                    '스케줄관리',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: -0.6,
                    ),
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () {
                    final today = dateOnly(DateTime.now());
                    setState(() => _focusedDay = today);
                    widget.onSelect(today);
                  },
                  icon: const Icon(Icons.today_rounded, size: 18),
                  label: const Text('오늘'),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
                child: TableCalendar<Occurrence>(
                  locale: 'ko_KR',
                  firstDay: DateTime(2000, 1, 1),
                  lastDay: DateTime(2100, 12, 31),
                  focusedDay: _focusedDay,
                  calendarFormat: _format,
                  availableCalendarFormats: const {
                    CalendarFormat.month: '월',
                    CalendarFormat.twoWeeks: '2주',
                    CalendarFormat.week: '주',
                  },
                  startingDayOfWeek: StartingDayOfWeek.sunday,
                  selectedDayPredicate: (d) => isSameDay(d, selected),
                  eventLoader: store.occurrencesOn,
                  onDaySelected: (sel, foc) {
                    setState(() => _focusedDay = foc);
                    widget.onSelect(dateOnly(sel));
                  },
                  onFormatChanged: (f) => setState(() => _format = f),
                  onPageChanged: (foc) => _focusedDay = foc,
                  rowHeight: 48,
                  headerStyle: HeaderStyle(
                    titleCentered: false,
                    formatButtonShowsNext: false,
                    titleTextFormatter: (d, l) => DateFormat('yyyy년 M월', l).format(d),
                    titleTextStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    formatButtonDecoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    formatButtonTextStyle: TextStyle(
                      color: scheme.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  daysOfWeekStyle: DaysOfWeekStyle(
                    weekdayStyle: TextStyle(color: scheme.onSurfaceVariant, fontWeight: FontWeight.w600),
                    weekendStyle: TextStyle(color: scheme.error.withValues(alpha: 0.8), fontWeight: FontWeight.w600),
                  ),
                  calendarStyle: CalendarStyle(
                    outsideDaysVisible: false,
                    weekendTextStyle: TextStyle(color: scheme.error.withValues(alpha: 0.85)),
                    todayDecoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    todayTextStyle: TextStyle(
                      color: scheme.onPrimaryContainer,
                      fontWeight: FontWeight.w800,
                    ),
                    selectedDecoration: const BoxDecoration(
                      gradient: kBrandGradient,
                      shape: BoxShape.circle,
                    ),
                    selectedTextStyle: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  calendarBuilders: CalendarBuilders<Occurrence>(
                    markerBuilder: (context, day, events) {
                      if (events.isEmpty) return null;
                      final colors = events.map((e) => e.schedule.category.color).take(3).toList();
                      return Positioned(
                        bottom: 4,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (final c in colors)
                              Container(
                                width: 5,
                                height: 5,
                                margin: const EdgeInsets.symmetric(horizontal: 1),
                                decoration: BoxDecoration(color: c, shape: BoxShape.circle),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
            child: Row(
              children: [
                Text(
                  DateFormat('M월 d일 EEEE', 'ko_KR').format(selected),
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(width: 8),
                if (items.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '$doneCount / ${items.length}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (items.isEmpty)
          const SliverToBoxAdapter(
            child: EmptyState(
              icon: Icons.event_available_rounded,
              message: '이 날은 일정이 없어요.\n아래 버튼으로 새 일정을 추가해 보세요.',
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
            sliver: SliverList.separated(
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) => ScheduleTile(occurrence: items[i]),
            ),
          ),
      ],
    );
  }
}
