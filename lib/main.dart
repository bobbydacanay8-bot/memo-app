import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:permission_handler/permission_handler.dart';
import 'app_state.dart';
import 'alarm_service.dart';
import 'auth_gate.dart';
import 'notes_page.dart';
import 'tasks_page.dart';
import 'folder_page.dart';
import 'habits_page.dart';
import 'settings_page.dart';
import 'alarm_page.dart';
import 'alarm_ringing_dialog.dart';

late SharedPreferences sharedPrefs;

void main() {
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    runApp(_ErrorApp(
      error: details.exception.toString(),
      stack: details.stack?.toString() ?? '',
    ));
  };

  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    try {
      sharedPrefs = await SharedPreferences.getInstance();
    } catch (e) {
      runApp(_ErrorApp(error: 'SharedPreferences failed: $e'));
      return;
    }

    try {
      await initAlarmServices();
    } catch (e) {
      debugPrint('❌ initAlarmServices failed: $e');
    }

    runApp(const MemoApp());
  }, (error, stack) {
    runApp(_ErrorApp(error: error.toString(), stack: stack.toString()));
  });
}

Future<void> initAlarmServices() async {
  if (kIsWeb) return;
  if (defaultTargetPlatform != TargetPlatform.android &&
      defaultTargetPlatform != TargetPlatform.iOS) {
    return;
  }

  try {
    await Permission.notification.request();
    if (defaultTargetPlatform == TargetPlatform.android) {
      await Permission.scheduleExactAlarm.request();
    }
    debugPrint('✅ Permissions OK');
  } catch (e) {
    debugPrint('❌ Permissions failed: $e');
  }

  try {
    await initAlarmService();
    debugPrint('✅ initAlarmService OK');
  } catch (e) {
    debugPrint('❌ initAlarmService failed: $e');
  }
}

// ── Error Screen ──────────────────────────────────────────────────
class _ErrorApp extends StatelessWidget {
  final String error;
  final String stack;

  const _ErrorApp({required this.error, this.stack = ''});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const Color(0xFF1C1C1E),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.error_outline, color: Colors.red, size: 48),
                const SizedBox(height: 16),
                const Text('App Crashed',
                    style: TextStyle(
                        color: Colors.red,
                        fontSize: 24,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                const Text('Screenshot this and send for fixing:',
                    style: TextStyle(color: Colors.grey, fontSize: 13)),
                const SizedBox(height: 16),
                Expanded(
                  child: SingleChildScrollView(
                    child: SelectableText(
                      'ERROR:\n$error\n\nSTACK:\n$stack',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontFamily: 'monospace'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Memo App ──────────────────────────────────────────────────────
class MemoApp extends StatefulWidget {
  const MemoApp({super.key});
  @override
  State<MemoApp> createState() => _MemoAppState();
}

class _MemoAppState extends State<MemoApp> {
  final AppState appState = AppState();

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appState,
      builder: (context, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: appState.darkMode
              ? ThemeData.dark(useMaterial3: true).copyWith(
                  colorScheme: const ColorScheme.dark(
                      primary: Color(0xFF9C7CF4), secondary: Color(0xFF7C5CBF)))
              : ThemeData(
                  useMaterial3: true,
                  colorScheme:
                      ColorScheme.fromSeed(seedColor: const Color(0xFF6B4EFF))),
          home: appState.isLoggedIn
              ? MainScreen(appState: appState)
              : AuthGate(appState: appState),
        );
      },
    );
  }
}

// ── Main Screen ───────────────────────────────────────────────────
class MainScreen extends StatefulWidget {
  final AppState appState;
  const MainScreen({super.key, required this.appState});
  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with WidgetsBindingObserver {
  int index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        AlarmService.startForegroundCheck(widget.appState,
            onAlarmFire: _handleAlarmFire);
        await AlarmService.scheduleAlarmNotifications(widget.appState.alarms);
        debugPrint('✅ Alarm system ready');
      } catch (e) {
        debugPrint('❌ Alarm setup failed: $e');
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    AlarmService.stopForegroundCheck();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      AlarmService.clearFiringState();
      AlarmService.scheduleAlarmNotifications(widget.appState.alarms);
    }
  }

  void _handleAlarmFire(Alarm alarm) async {
    await AlarmService.fireAlarm(alarm);
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlarmRingingDialog(alarm: alarm),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      NotesPage(appState: widget.appState),
      TasksPage(appState: widget.appState),
      FolderPage(appState: widget.appState),
      HabitsPage(appState: widget.appState),
      AlarmPage(appState: widget.appState),
      SettingsPage(appState: widget.appState),
    ];

    return Scaffold(
      body: pages[index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => index = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.note_alt_outlined),
              selectedIcon: Icon(Icons.note_alt),
              label: 'Notes'),
          NavigationDestination(
              icon: Icon(Icons.check_circle_outline),
              selectedIcon: Icon(Icons.check_circle),
              label: 'Tasks'),
          NavigationDestination(
              icon: Icon(Icons.folder_outlined),
              selectedIcon: Icon(Icons.folder),
              label: 'Folders'),
          NavigationDestination(
              icon: Icon(Icons.loop_outlined),
              selectedIcon: Icon(Icons.loop),
              label: 'Habits'),
          NavigationDestination(
              icon: Icon(Icons.alarm_outlined),
              selectedIcon: Icon(Icons.alarm),
              label: 'Alarm'),
          NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings),
              label: 'Settings'),
        ],
      ),
    );
  }
}
