import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/schedule.dart';
import '../state/schedule_store.dart';
import '../widgets/schedule_tile.dart';
import 'edit_screen.dart';
import 'photo_viewer.dart';

/// 일정 상세 화면
class DetailScreen extends StatelessWidget {
  const DetailScreen({super.key, required this.scheduleId, required this.day});

  final String scheduleId;

  /// 반복 일정에서 어느 날짜 회차를 보고 있는지
  final DateTime day;

  Future<void> _delete(BuildContext context, Schedule s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('일정을 삭제할까요?'),
        content: Text(s.isRepeating
            ? '반복 일정 전체와 첨부 사진이 삭제되며 되돌릴 수 없습니다.'
            : '첨부 사진도 함께 삭제되며 되돌릴 수 없습니다.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('취소')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(c).colorScheme.error),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('삭제'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final nav = Navigator.of(context);
    await context.read<ScheduleStore>().delete(s);
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ScheduleStore>();
    final s = store.byId(scheduleId);
    if (s == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(icon: Icons.event_busy_rounded, message: '삭제되었거나 찾을 수 없는 일정입니다.'),
      );
    }
    final viewDay = s.isRepeating && s.occursOn(day) ? dateOnly(day) : dateOnly(s.start);
    final done = s.isDoneOn(viewDay);
    final theme = Theme.of(context);
    final color = s.category.color;

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: '수정',
            icon: const Icon(Icons.edit_rounded),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
              fullscreenDialog: true,
              builder: (_) => EditScreen(scheduleId: s.id),
            )),
          ),
          IconButton(
            tooltip: '삭제',
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () => _delete(context, s),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [color, Color.lerp(color, Colors.black, 0.25)!],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(s.category.icon, color: Colors.white, size: 18),
                    const SizedBox(width: 6),
                    Text(s.category.label,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                    const Spacer(),
                    if (done)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text('완료',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  s.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  DateFormat('yyyy년 M월 d일 EEEE', 'ko_KR').format(viewDay),
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  formatTimeRange(s, viewDay),
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.9)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                _InfoRow(icon: Icons.repeat_rounded, label: '반복', value: s.repeat.label),
                const Divider(height: 1, indent: 56),
                _InfoRow(
                  icon: Icons.notifications_rounded,
                  label: '알림',
                  value: ReminderOption.labelOf(s.reminderMinutes, s.allDay),
                ),
                if (s.isRepeating) ...[
                  const Divider(height: 1, indent: 56),
                  _InfoRow(
                    icon: Icons.play_arrow_rounded,
                    label: '시작일',
                    value: DateFormat('yyyy. M. d', 'ko_KR').format(s.start),
                  ),
                ],
              ],
            ),
          ),
          if (s.memo.isNotEmpty) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.notes_rounded, color: theme.colorScheme.onSurfaceVariant),
                    const SizedBox(width: 16),
                    Expanded(child: SelectableText(s.memo, style: const TextStyle(height: 1.5))),
                  ],
                ),
              ),
            ),
          ],
          if (s.photoPaths.isNotEmpty) ...[
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Text('사진 ${s.photoPaths.length}장',
                  style: TextStyle(fontWeight: FontWeight.w800, color: theme.colorScheme.primary)),
            ),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: s.photoPaths.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
              ),
              itemBuilder: (_, i) => GestureDetector(
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => PhotoViewer(paths: s.photoPaths, initialIndex: i),
                )),
                child: Hero(
                  tag: s.photoPaths[i],
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      File(s.photoPaths[i]),
                      fit: BoxFit.cover,
                      cacheWidth: 360,
                      errorBuilder: (_, _, _) => Container(
                        color: theme.colorScheme.surfaceContainerHighest,
                        child: const Icon(Icons.broken_image_rounded),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: done ? theme.colorScheme.surfaceContainerHighest : color,
        foregroundColor: done ? theme.colorScheme.onSurface : Colors.white,
        onPressed: () => context.read<ScheduleStore>().toggleDone(s, viewDay),
        icon: Icon(done ? Icons.undo_rounded : Icons.check_rounded),
        label: Text(done ? '완료 취소' : '완료로 표시',
            style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(icon),
        title: Text(label),
        trailing: Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      );
}
