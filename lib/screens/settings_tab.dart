import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/schedule.dart';
import '../services/notification_service.dart';
import '../state/schedule_store.dart';
import '../state/settings_store.dart';

class SettingsTab extends StatefulWidget {
  const SettingsTab({super.key});

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> with WidgetsBindingObserver {
  final _noti = NotificationService.instance;
  bool? _enabled;
  bool? _exact;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // 시스템 설정에서 돌아오면 권한 상태를 다시 확인
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final enabled = await _noti.areNotificationsEnabled();
    final exact = await _noti.canScheduleExact();
    if (!mounted) return;
    final changed = _enabled != null && (enabled != _enabled || exact != _exact);
    setState(() {
      _enabled = enabled;
      _exact = exact;
    });
    if (changed) await context.read<ScheduleStore>().rescheduleAllNotifications();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsStore>();
    final store = context.watch<ScheduleStore>();
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 16),
          child: Text('설정', style: theme.appBarTheme.titleTextStyle),
        ),
        _title('화면'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('테마', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(value: ThemeMode.system, label: Text('시스템'), icon: Icon(Icons.brightness_auto_rounded)),
                      ButtonSegment(value: ThemeMode.light, label: Text('밝게'), icon: Icon(Icons.light_mode_rounded)),
                      ButtonSegment(value: ThemeMode.dark, label: Text('어둡게'), icon: Icon(Icons.dark_mode_rounded)),
                    ],
                    selected: {settings.themeMode},
                    onSelectionChanged: (v) => settings.setThemeMode(v.first),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        _title('알림'),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.notifications_active_rounded),
                title: const Text('기본 알림'),
                subtitle: const Text('새 일정을 만들 때 적용'),
                trailing: DropdownButton<int?>(
                  value: settings.defaultReminder,
                  underline: const SizedBox(),
                  items: [
                    for (final o in ReminderOption.timed)
                      DropdownMenuItem<int?>(value: o.minutes, child: Text(o.label)),
                  ],
                  onChanged: settings.setDefaultReminder,
                ),
              ),
              const Divider(height: 1, indent: 56),
              ListTile(
                leading: Icon(
                  _enabled == true ? Icons.check_circle_rounded : Icons.error_outline_rounded,
                  color: _enabled == true ? Colors.green : theme.colorScheme.error,
                ),
                title: const Text('알림 권한'),
                subtitle: Text(_enabled == null ? '확인 중…' : (_enabled! ? '허용됨' : '꺼져 있음')),
                trailing: _enabled == false
                    ? FilledButton.tonal(
                        onPressed: () async {
                          await _noti.requestNotificationPermission();
                          await _refresh();
                        },
                        child: const Text('허용하기'),
                      )
                    : null,
              ),
              const Divider(height: 1, indent: 56),
              ListTile(
                leading: Icon(
                  _exact == true ? Icons.alarm_on_rounded : Icons.alarm_off_rounded,
                  color: _exact == true ? Colors.green : theme.colorScheme.error,
                ),
                title: const Text('정확한 시간 알림'),
                subtitle: Text(_exact == null
                    ? '확인 중…'
                    : (_exact! ? '정시에 알림' : '허용하지 않으면 알림이 몇 분 늦을 수 있어요')),
                trailing: _exact == false
                    ? FilledButton.tonal(
                        onPressed: () async {
                          await _noti.requestExactAlarmPermission();
                          await _refresh();
                        },
                        child: const Text('허용하기'),
                      )
                    : null,
              ),
              const Divider(height: 1, indent: 56),
              ListTile(
                leading: const Icon(Icons.campaign_rounded),
                title: const Text('테스트 알림 보내기'),
                onTap: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  await _noti.showTest();
                  if (_enabled == false) {
                    messenger.showSnackBar(
                      const SnackBar(content: Text('알림 권한이 꺼져 있어 표시되지 않을 수 있어요.')),
                    );
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _title('정보'),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.asset('assets/icon/app_icon.png', width: 40, height: 40),
                ),
                title: const Text('스케줄관리', style: TextStyle(fontWeight: FontWeight.w800)),
                subtitle: const Text('버전 1.0.0'),
              ),
              const Divider(height: 1, indent: 72),
              ListTile(
                leading: const Icon(Icons.event_note_rounded),
                title: const Text('저장된 일정'),
                trailing: Text('${store.all.length}개',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
              const Divider(height: 1, indent: 56),
              const ListTile(
                leading: Icon(Icons.phone_android_rounded),
                title: Text('저장 위치'),
                subtitle: Text('모든 일정과 사진은 이 휴대폰에만 저장됩니다. 앱을 삭제하면 함께 지워져요.'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _title(String t) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 8),
        child: Text(
          t,
          style: TextStyle(fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.primary),
        ),
      );
}
