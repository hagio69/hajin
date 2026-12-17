import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/schedule.dart';
import '../screens/detail_screen.dart';
import '../state/schedule_store.dart';

String formatTimeRange(Schedule s, DateTime day) {
  if (s.allDay) return '종일';
  final f = DateFormat('a h:mm', 'ko_KR');
  final start = s.startOn(day);
  if (s.end == null) return f.format(start);
  final dur = s.end!.difference(s.start);
  final end = start.add(dur);
  final sameDay = dateOnly(end) == dateOnly(start);
  return sameDay
      ? '${f.format(start)} – ${f.format(end)}'
      : '${f.format(start)} – ${DateFormat('M/d a h:mm', 'ko_KR').format(end)}';
}

/// 일정 회차 카드
class ScheduleTile extends StatelessWidget {
  const ScheduleTile({super.key, required this.occurrence});

  final Occurrence occurrence;

  @override
  Widget build(BuildContext context) {
    final s = occurrence.schedule;
    final done = occurrence.isDone;
    final theme = Theme.of(context);
    final color = s.category.color;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => DetailScreen(scheduleId: s.id, day: occurrence.day),
        )),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 6, color: done ? color.withValues(alpha: 0.3) : color),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        s.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          decoration: done ? TextDecoration.lineThrough : null,
                          color: done
                              ? theme.colorScheme.onSurface.withValues(alpha: 0.45)
                              : null,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 8,
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _Meta(icon: Icons.schedule_rounded, text: formatTimeRange(s, occurrence.day)),
                          _Meta(icon: s.category.icon, text: s.category.label, color: color),
                          if (s.isRepeating) _Meta(icon: Icons.repeat_rounded, text: s.repeat.label),
                          if (s.reminderMinutes != null)
                            const _Meta(icon: Icons.notifications_active_rounded, text: ''),
                          if (s.photoPaths.isNotEmpty)
                            _Meta(icon: Icons.photo_rounded, text: '${s.photoPaths.length}'),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (s.photoPaths.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.file(
                      File(s.photoPaths.first),
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                      cacheWidth: 144,
                      errorBuilder: (_, _, _) => const SizedBox(width: 48),
                    ),
                  ),
                ),
              IconButton(
                tooltip: done ? '완료 취소' : '완료',
                onPressed: () => context.read<ScheduleStore>().toggleDone(s, occurrence.day),
                icon: Icon(
                  done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                  color: done ? color : theme.colorScheme.outline,
                  size: 28,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text, this.color});
  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: c),
        if (text.isNotEmpty) ...[
          const SizedBox(width: 3),
          Text(text, style: TextStyle(fontSize: 12.5, color: c, fontWeight: FontWeight.w500)),
        ],
      ],
    );
  }
}

/// 빈 화면 안내
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.message});
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: c.withValues(alpha: 0.5)),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center, style: TextStyle(color: c)),
        ],
      ),
    );
  }
}
