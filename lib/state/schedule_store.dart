import 'package:flutter/foundation.dart';

import '../models/schedule.dart';
import '../services/notification_service.dart';
import '../services/photo_service.dart';
import '../services/storage_service.dart';

/// 일정 목록 상태 (ChangeNotifier)
class ScheduleStore extends ChangeNotifier {
  ScheduleStore({
    StorageService? storage,
    NotificationService? notifications,
    PhotoService? photos,
  })  : _storage = storage ?? StorageService(),
        _notifications = notifications ?? NotificationService.instance,
        _photos = photos ?? PhotoService();

  final StorageService _storage;
  final NotificationService _notifications;
  final PhotoService _photos;

  final List<Schedule> _items = [];
  bool _loaded = false;

  bool get loaded => _loaded;
  List<Schedule> get all => List.unmodifiable(_items);

  Future<void> load() async {
    _items
      ..clear()
      ..addAll(await _storage.loadSchedules());
    _loaded = true;
    notifyListeners();
    // 재부팅·시간대 변경 등에 대비해 알림을 다시 예약
    await _notifications.rescheduleAll(_items);
  }

  Schedule? byId(String id) {
    for (final s in _items) {
      if (s.id == id) return s;
    }
    return null;
  }

  /// 새 일정 ID와 알림 ID 생성
  ({String id, int notificationId}) newIds() {
    final now = DateTime.now().microsecondsSinceEpoch;
    var nid = (now ~/ 1000) % 2000000000;
    while (_items.any((e) => e.notificationId == nid)) {
      nid = (nid + 1) % 2000000000;
    }
    return (id: 's$now', notificationId: nid);
  }

  /// 해당 날짜의 일정 회차 (시간순, 종일 일정 먼저)
  List<Occurrence> occurrencesOn(DateTime day) {
    final list = _items
        .where((s) => s.occursOn(day))
        .map((s) => Occurrence(s, dateOnly(day)))
        .toList();
    list.sort((a, b) {
      if (a.schedule.allDay != b.schedule.allDay) {
        return a.schedule.allDay ? -1 : 1;
      }
      final t = a.startTime.compareTo(b.startTime);
      return t != 0 ? t : a.schedule.title.compareTo(b.schedule.title);
    });
    return list;
  }

  /// from부터 days일 동안의 회차를 날짜별로
  Map<DateTime, List<Occurrence>> upcoming({
    required DateTime from,
    int days = 30,
    Set<ScheduleCategory>? categories,
    bool includeDone = true,
  }) {
    final result = <DateTime, List<Occurrence>>{};
    var day = dateOnly(from);
    for (var i = 0; i < days; i++) {
      final list = occurrencesOn(day).where((o) {
        if (categories != null &&
            categories.isNotEmpty &&
            !categories.contains(o.schedule.category)) {
          return false;
        }
        if (!includeDone && o.isDone) return false;
        return true;
      }).toList();
      if (list.isNotEmpty) result[day] = list;
      day = DateTime(day.year, day.month, day.day + 1);
    }
    return result;
  }

  /// 제목·메모 검색
  List<Schedule> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return [];
    final list = _items
        .where((s) =>
            s.title.toLowerCase().contains(q) ||
            s.memo.toLowerCase().contains(q))
        .toList();
    list.sort((a, b) => b.start.compareTo(a.start));
    return list;
  }

  Future<void> upsert(Schedule s) async {
    final idx = _items.indexWhere((e) => e.id == s.id);
    if (idx >= 0) {
      final old = _items[idx];
      final removed = old.photoPaths.where((p) => !s.photoPaths.contains(p));
      await _photos.deletePhotos(removed.toList());
      _items[idx] = s;
    } else {
      _items.add(s);
    }
    notifyListeners();
    await _save();
    await _notifications.schedule(s);
  }

  Future<void> delete(Schedule s) async {
    _items.removeWhere((e) => e.id == s.id);
    notifyListeners();
    await _save();
    await _notifications.cancel(s);
    await _photos.deletePhotos(s.photoPaths);
  }

  Future<void> toggleDone(Schedule s, DateTime day) async {
    s.toggleDoneOn(day);
    notifyListeners();
    await _save();
  }

  Future<void> rescheduleAllNotifications() =>
      _notifications.rescheduleAll(_items);

  Future<void> _save() => _storage.saveSchedules(_items);
}
