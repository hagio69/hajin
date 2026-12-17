import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/schedule.dart';
import '../services/notification_service.dart';
import '../services/photo_service.dart';
import '../state/schedule_store.dart';
import '../state/settings_store.dart';
import 'calendar_tab.dart';
import 'edit_screen.dart';
import 'list_tab.dart';
import 'settings_tab.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  DateTime _selectedDay = dateOnly(DateTime.now());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _onFirstFrame());
  }

  Future<void> _onFirstFrame() async {
    final settings = context.read<SettingsStore>();
    final store = context.read<ScheduleStore>();

    // 첫 실행 시 알림 권한 요청 (Android 13 이상)
    if (!settings.askedPermission) {
      await settings.markAskedPermission();
      final ok = await NotificationService.instance.requestNotificationPermission();
      if (ok) await store.rescheduleAllNotifications();
    }

    // 사진 촬영 중 앱이 종료되었으면 알려 줌
    final lost = await PhotoService().recoverLostPhoto();
    if (lost != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('촬영 중 앱이 종료되어 사진을 저장하지 못했습니다. 다시 촬영해 주세요.')),
      );
      await PhotoService().deletePhotos([lost]);
    }
  }

  Future<void> _add() async {
    final initial = _tab == 0 ? _selectedDay : dateOnly(DateTime.now());
    await Navigator.of(context).push(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => EditScreen(initialDay: initial),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      CalendarTab(
        selectedDay: _selectedDay,
        onSelect: (d) => setState(() => _selectedDay = d),
      ),
      const ListTab(),
      const SettingsTab(),
    ];
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(index: _tab, children: pages),
      ),
      floatingActionButton: _tab == 2
          ? null
          : FloatingActionButton.extended(
              onPressed: _add,
              icon: const Icon(Icons.add_rounded),
              label: const Text('일정 추가', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: '캘린더',
          ),
          NavigationDestination(
            icon: Icon(Icons.view_agenda_outlined),
            selectedIcon: Icon(Icons.view_agenda_rounded),
            label: '목록',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: '설정',
          ),
        ],
      ),
    );
  }
}
