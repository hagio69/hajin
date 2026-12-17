import 'package:flutter/material.dart';

import '../services/storage_service.dart';

/// 앱 설정 상태 (ChangeNotifier)
class SettingsStore extends ChangeNotifier {
  SettingsStore({StorageService? storage})
      : _storage = storage ?? StorageService();

  final StorageService _storage;

  static const _kTheme = 'theme_mode';
  static const _kDefaultReminder = 'default_reminder';
  static const _kAskedPermission = 'asked_notification_permission';

  ThemeMode _themeMode = ThemeMode.system;
  int? _defaultReminder = 10;
  bool _askedPermission = false;

  ThemeMode get themeMode => _themeMode;
  int? get defaultReminder => _defaultReminder;
  bool get askedPermission => _askedPermission;

  Future<void> load() async {
    final t = await _storage.getString(_kTheme);
    _themeMode = ThemeMode.values.firstWhere(
      (m) => m.name == t,
      orElse: () => ThemeMode.system,
    );
    final r = await _storage.getInt(_kDefaultReminder);
    _defaultReminder = r == null ? 10 : (r < 0 ? null : r);
    _askedPermission = await _storage.getBool(_kAskedPermission) ?? false;
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    await _storage.setString(_kTheme, mode.name);
  }

  Future<void> setDefaultReminder(int? minutes) async {
    _defaultReminder = minutes;
    notifyListeners();
    await _storage.setInt(_kDefaultReminder, minutes ?? -1);
  }

  Future<void> markAskedPermission() async {
    _askedPermission = true;
    await _storage.setBool(_kAskedPermission, true);
  }
}
