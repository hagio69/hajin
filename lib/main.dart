import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'screens/detail_screen.dart';
import 'screens/home_screen.dart';
import 'services/notification_service.dart';
import 'state/schedule_store.dart';
import 'state/settings_store.dart';
import 'theme.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ko_KR');

  final notifications = NotificationService.instance;
  await notifications.init();

  final settings = SettingsStore();
  await settings.load();
  final store = ScheduleStore();
  await store.load();

  // 알림을 누르면 해당 일정 상세 화면으로 이동
  void openSchedule(String id) {
    final s = store.byId(id);
    final nav = navigatorKey.currentState;
    if (s == null || nav == null) return;
    nav.push(MaterialPageRoute(
      builder: (_) => DetailScreen(scheduleId: s.id, day: DateTime.now()),
    ));
  }

  notifications.onOpenSchedule = openSchedule;

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider.value(value: store),
      ],
      child: const ScheduleApp(),
    ),
  );

  final launchId = notifications.launchScheduleId;
  if (launchId != null) {
    WidgetsBinding.instance.addPostFrameCallback((_) => openSchedule(launchId));
  }
}

class ScheduleApp extends StatelessWidget {
  const ScheduleApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeMode = context.select<SettingsStore, ThemeMode>((s) => s.themeMode);
    return MaterialApp(
      title: '스케줄관리',
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: themeMode,
      locale: const Locale('ko', 'KR'),
      supportedLocales: const [Locale('ko', 'KR'), Locale('en', 'US')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const HomeScreen(),
    );
  }
}
