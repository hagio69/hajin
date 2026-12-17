import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/schedule.dart';

/// 일정 알림 예약 / 취소 / 권한 처리
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const String _channelId = 'schedule_reminders';
  static const String _channelName = '일정 알림';
  static const String _channelDesc = '예약한 일정 시간을 알려 줍니다.';
  static const String _icon = 'ic_stat_schedule';

  bool _ready = false;

  /// 알림을 눌렀을 때 호출 (payload = 일정 ID)
  void Function(String scheduleId)? onOpenSchedule;

  /// 앱이 알림 탭으로 실행된 경우의 일정 ID
  String? launchScheduleId;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  Future<void> init() async {
    if (_ready) return;
    _setupTimeZone();

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings(_icon),
      ),
      onDidReceiveNotificationResponse: (response) {
        final id = response.payload;
        if (id != null && id.isNotEmpty) onOpenSchedule?.call(id);
      },
    );

    await _android?.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelId,
        _channelName,
        description: _channelDesc,
        importance: Importance.high,
      ),
    );

    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      launchScheduleId = launch!.notificationResponse?.payload;
    }
    _ready = true;
  }

  /// 기기 시간대와 같은 오프셋의 IANA 시간대를 찾아 설정 (한국은 Asia/Seoul)
  void _setupTimeZone() {
    tzdata.initializeTimeZones();
    final offset = DateTime.now().timeZoneOffset;
    const preferred = [
      'Asia/Seoul',
      'Asia/Tokyo',
      'Asia/Shanghai',
      'Europe/London',
      'Europe/Berlin',
      'America/New_York',
      'America/Los_Angeles',
    ];
    final now = DateTime.now().millisecondsSinceEpoch;
    bool matches(tz.Location l) => l.timeZone(now).offset == offset;

    for (final name in preferred) {
      final tz.Location loc;
      try {
        loc = tz.getLocation(name);
      } catch (_) {
        continue;
      }
      if (matches(loc)) {
        tz.setLocalLocation(loc);
        return;
      }
    }
    for (final loc in tz.timeZoneDatabase.locations.values) {
      if (matches(loc)) {
        tz.setLocalLocation(loc);
        return;
      }
    }
    tz.setLocalLocation(tz.UTC);
  }

  // ───────────────────────── 권한 ─────────────────────────

  Future<bool> areNotificationsEnabled() async =>
      await _android?.areNotificationsEnabled() ?? false;

  Future<bool> requestNotificationPermission() async =>
      await _android?.requestNotificationsPermission() ?? false;

  Future<bool> canScheduleExact() async =>
      await _android?.canScheduleExactNotifications() ?? false;

  Future<bool> requestExactAlarmPermission() async =>
      await _android?.requestExactAlarmsPermission() ?? false;

  // ───────────────────────── 예약 ─────────────────────────

  NotificationDetails _details(String body) => NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDesc,
          icon: _icon,
          importance: Importance.high,
          priority: Priority.high,
          category: AndroidNotificationCategory.reminder,
          color: const Color(0xFF6D5DF5),
          styleInformation: BigTextStyleInformation(body),
        ),
      );

  /// 알림 기준 시각 (종일 일정은 오전 9시)
  DateTime _baseTime(Schedule s, DateTime day) => s.allDay
      ? DateTime(day.year, day.month, day.day, 9)
      : s.startOn(day);

  String _bodyFor(Schedule s) {
    final parts = <String>[];
    if (s.allDay) {
      parts.add('종일');
    } else {
      final h = s.start.hour;
      final m = s.start.minute.toString().padLeft(2, '0');
      final ampm = h < 12 ? '오전' : '오후';
      final hh = h % 12 == 0 ? 12 : h % 12;
      parts.add('$ampm $hh:$m');
    }
    parts.add(s.category.label);
    if (s.memo.trim().isNotEmpty) parts.add(s.memo.trim());
    return parts.join(' · ');
  }

  Future<void> schedule(Schedule s) async {
    await cancel(s);
    final minutes = s.reminderMinutes;
    if (minutes == null) return;
    final now = DateTime.now();

    DateTime? trigger;
    DateTimeComponents? match;

    if (!s.isRepeating) {
      final t = _baseTime(s, s.start).subtract(Duration(minutes: minutes));
      if (t.isAfter(now)) trigger = t;
    } else {
      // 지금 이후 첫 알림 회차를 찾음
      var day = dateOnly(s.start);
      final today = dateOnly(now);
      if (day.isBefore(today)) day = today.subtract(const Duration(days: 2));
      for (var i = 0; i < 800; i++) {
        if (s.occursOn(day)) {
          final t = _baseTime(s, day).subtract(Duration(minutes: minutes));
          if (t.isAfter(now)) {
            trigger = t;
            break;
          }
        }
        day = DateTime(day.year, day.month, day.day + 1);
      }
      match = switch (s.repeat) {
        RepeatRule.daily => DateTimeComponents.time,
        RepeatRule.weekly => DateTimeComponents.dayOfWeekAndTime,
        RepeatRule.monthly => DateTimeComponents.dayOfMonthAndTime,
        RepeatRule.none => null,
      };
    }
    if (trigger == null) return;

    final exact = await canScheduleExact();
    final body = _bodyFor(s);
    try {
      await _plugin.zonedSchedule(
        id: s.notificationId,
        title: s.title,
        body: body,
        scheduledDate: tz.TZDateTime.from(trigger, tz.local),
        notificationDetails: _details(body),
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: match,
        payload: s.id,
      );
    } catch (e) {
      debugPrint('알림 예약 실패: $e');
    }
  }

  Future<void> cancel(Schedule s) => _plugin.cancel(id: s.notificationId);

  /// 전체 재예약 (앱 시작 시 / 권한 변경 후)
  Future<void> rescheduleAll(Iterable<Schedule> items) async {
    await _plugin.cancelAll();
    for (final s in items) {
      await schedule(s);
    }
  }

  Future<void> showTest() => _plugin.show(
        id: 999999,
        title: '스케줄관리 알림 테스트',
        body: '알림이 정상적으로 표시됩니다.',
        notificationDetails: _details('알림이 정상적으로 표시됩니다.'),
      );
}
