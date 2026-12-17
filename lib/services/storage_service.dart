import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/schedule.dart';

/// 휴대폰 내부(SharedPreferences)에 일정과 설정을 JSON으로 저장
class StorageService {
  static const _kSchedules = 'schedules_v1';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<List<Schedule>> loadSchedules() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_kSchedules);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .map((e) => Schedule.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveSchedules(List<Schedule> items) async {
    final prefs = await _prefs;
    await prefs.setString(
      _kSchedules,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  Future<String?> getString(String key) async => (await _prefs).getString(key);
  Future<void> setString(String key, String value) async =>
      (await _prefs).setString(key, value);
  Future<int?> getInt(String key) async => (await _prefs).getInt(key);
  Future<void> setInt(String key, int value) async =>
      (await _prefs).setInt(key, value);
  Future<void> remove(String key) async => (await _prefs).remove(key);
  Future<bool?> getBool(String key) async => (await _prefs).getBool(key);
  Future<void> setBool(String key, bool value) async =>
      (await _prefs).setBool(key, value);
}
