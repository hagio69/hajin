import 'package:flutter/material.dart';

/// 일정 분류
enum ScheduleCategory {
  work('업무', Icons.work_rounded, Color(0xFF4F46E5)),
  personal('개인', Icons.person_rounded, Color(0xFF0EA5A4)),
  study('공부', Icons.menu_book_rounded, Color(0xFFF59E0B)),
  meeting('약속', Icons.groups_rounded, Color(0xFFEC4899)),
  health('건강', Icons.favorite_rounded, Color(0xFF10B981)),
  etc('기타', Icons.label_rounded, Color(0xFF64748B));

  const ScheduleCategory(this.label, this.icon, this.color);
  final String label;
  final IconData icon;
  final Color color;

  static ScheduleCategory fromName(String? name) => ScheduleCategory.values
      .firstWhere((c) => c.name == name, orElse: () => ScheduleCategory.etc);
}

/// 반복 규칙
enum RepeatRule {
  none('반복 안 함'),
  daily('매일'),
  weekly('매주'),
  monthly('매월');

  const RepeatRule(this.label);
  final String label;

  static RepeatRule fromName(String? name) => RepeatRule.values
      .firstWhere((r) => r.name == name, orElse: () => RepeatRule.none);
}

/// 알림 옵션 (분 단위, null = 알림 없음)
class ReminderOption {
  const ReminderOption(this.minutes, this.label);
  final int? minutes;
  final String label;

  static const List<ReminderOption> timed = [
    ReminderOption(null, '알림 없음'),
    ReminderOption(0, '정각'),
    ReminderOption(5, '5분 전'),
    ReminderOption(10, '10분 전'),
    ReminderOption(30, '30분 전'),
    ReminderOption(60, '1시간 전'),
    ReminderOption(180, '3시간 전'),
    ReminderOption(1440, '하루 전'),
  ];

  /// 종일 일정은 당일 오전 9시를 기준으로 계산
  static const List<ReminderOption> allDay = [
    ReminderOption(null, '알림 없음'),
    ReminderOption(0, '당일 오전 9시'),
    ReminderOption(1440, '전날 오전 9시'),
  ];

  static String labelOf(int? minutes, bool isAllDay) {
    final list = isAllDay ? allDay : timed;
    for (final o in list) {
      if (o.minutes == minutes) return o.label;
    }
    if (minutes == null) return '알림 없음';
    return '$minutes분 전';
  }
}

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// 일정 1건
class Schedule {
  Schedule({
    required this.id,
    required this.notificationId,
    required this.title,
    required this.start,
    this.end,
    this.allDay = false,
    this.memo = '',
    this.category = ScheduleCategory.personal,
    this.repeat = RepeatRule.none,
    this.reminderMinutes,
    List<String>? photoPaths,
    Set<String>? completedDays,
    DateTime? createdAt,
  })  : photoPaths = photoPaths ?? <String>[],
        completedDays = completedDays ?? <String>{},
        createdAt = createdAt ?? DateTime.now();

  final String id;

  /// 알림 예약에 쓰는 정수 ID (저장해서 재사용)
  final int notificationId;
  String title;
  DateTime start;
  DateTime? end;
  bool allDay;
  String memo;
  ScheduleCategory category;
  RepeatRule repeat;
  int? reminderMinutes;
  List<String> photoPaths;

  /// 완료 처리한 날짜(yyyy-MM-dd). 반복 일정은 회차별로 저장
  Set<String> completedDays;
  final DateTime createdAt;

  bool get isRepeating => repeat != RepeatRule.none;

  /// 해당 날짜에 일정이 있는지
  bool occursOn(DateTime day) {
    final d = dateOnly(day);
    final s = dateOnly(start);
    if (d.isBefore(s)) return false;
    switch (repeat) {
      case RepeatRule.none:
        final e = end != null ? dateOnly(end!) : s;
        return !d.isAfter(e.isBefore(s) ? s : e);
      case RepeatRule.daily:
        return true;
      case RepeatRule.weekly:
        return d.weekday == s.weekday;
      case RepeatRule.monthly:
        return d.day == s.day;
    }
  }

  /// 특정 날짜 회차의 시작 시각
  DateTime startOn(DateTime day) {
    if (!isRepeating) return start;
    return DateTime(day.year, day.month, day.day, start.hour, start.minute);
  }

  /// 완료 여부: 반복 일정은 해당 날짜 기준, 단일 일정은 시작일 기준
  bool isDoneOn(DateTime day) =>
      completedDays.contains(dayKey(isRepeating ? day : start));

  void toggleDoneOn(DateTime day) {
    final key = dayKey(isRepeating ? day : start);
    if (!completedDays.remove(key)) completedDays.add(key);
  }

  Schedule copy() => Schedule.fromJson(toJson());

  Map<String, dynamic> toJson() => {
        'id': id,
        'notificationId': notificationId,
        'title': title,
        'start': start.toIso8601String(),
        'end': end?.toIso8601String(),
        'allDay': allDay,
        'memo': memo,
        'category': category.name,
        'repeat': repeat.name,
        'reminderMinutes': reminderMinutes,
        'photoPaths': List<String>.of(photoPaths),
        'completedDays': completedDays.toList(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory Schedule.fromJson(Map<String, dynamic> j) => Schedule(
        id: j['id'] as String,
        notificationId: (j['notificationId'] as num).toInt(),
        title: j['title'] as String? ?? '',
        start: DateTime.parse(j['start'] as String),
        end: j['end'] == null ? null : DateTime.parse(j['end'] as String),
        allDay: j['allDay'] as bool? ?? false,
        memo: j['memo'] as String? ?? '',
        category: ScheduleCategory.fromName(j['category'] as String?),
        repeat: RepeatRule.fromName(j['repeat'] as String?),
        reminderMinutes: (j['reminderMinutes'] as num?)?.toInt(),
        photoPaths: List<String>.from(j['photoPaths'] as List? ?? const []),
        completedDays: Set<String>.from(j['completedDays'] as List? ?? const []),
        createdAt: j['createdAt'] == null
            ? null
            : DateTime.parse(j['createdAt'] as String),
      );
}

/// 화면에 표시할 특정 날짜의 일정 회차
class Occurrence {
  const Occurrence(this.schedule, this.day);
  final Schedule schedule;
  final DateTime day;

  DateTime get startTime => schedule.startOn(day);
  bool get isDone => schedule.isDoneOn(day);
}
