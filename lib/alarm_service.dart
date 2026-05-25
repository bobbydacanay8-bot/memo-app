import 'dart:async';
import 'package:alarm/alarm.dart' as alarm_pkg;
import 'package:flutter/foundation.dart';
// ignore: unnecessary_import
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'app_state.dart';

////////////////////////////////////////////////
/// ALARM SOUNDS REGISTRY
////////////////////////////////////////////////

class AlarmSounds {
  static const Map<String, String> _sounds = {
    'alarm_classic': 'sounds/alarm_classic.mp3',
    'alarm_gentle': 'sounds/alarm_gentle.mp3',
    'alarm_digital': 'sounds/alarm_digital.mp3',
    'alarm_bells': 'sounds/alarm_bells.mp3',
  };

  static const Map<String, String> labels = {
    'alarm_classic': '🔔 Classic',
    'alarm_gentle': '🎵 Gentle',
    'alarm_digital': '📱 Digital',
    'alarm_bells': '🔕 Bells',
  };

  static String assetPath(String key) =>
      _sounds[key] ?? _sounds['alarm_classic']!;

  static List<String> get keys => _sounds.keys.toList();
}

// Safe platform checks — no dart:io needed
bool get _isAndroid =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
bool get _isIOS => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
bool get _isMobile => _isAndroid || _isIOS;

////////////////////////////////////////////////
/// INIT — call once before runApp()
////////////////////////////////////////////////

Future<void> initAlarmService() async {
  if (!_isMobile) {
    debugPrint('⚠️ Alarm not supported on this platform');
    return;
  }
  await alarm_pkg.Alarm.init();
  debugPrint('✅ Alarm package initialized');
}

////////////////////////////////////////////////
/// ALARM SERVICE
////////////////////////////////////////////////

class AlarmService {
  AlarmService._();

  static StreamSubscription<alarm_pkg.AlarmSettings>? _ringingSubscription;
  static Timer? _alarmCheckTimer;
  static String? _firingAlarmId;

  // ── Permissions ──────────────────────────────────────────────────
  static Future<void> requestPermissions() async {
    if (!_isMobile) return;
    await Permission.notification.request();
    if (_isAndroid) {
      await Permission.scheduleExactAlarm.request();
    }
    debugPrint('✅ Permissions requested');
  }

  // ── Foreground check ─────────────────────────────────────────────
  static void startForegroundCheck(
    AppState appState, {
    required Function(Alarm) onAlarmFire,
  }) {
    if (!_isMobile) return;

    _ringingSubscription?.cancel();
    _ringingSubscription =
        // ignore: deprecated_member_use
        alarm_pkg.Alarm.ringStream.stream.listen((alarmSettings) {
      if (appState.alarms.isEmpty) return;

      Alarm? match;
      for (final a in appState.alarms) {
        final baseId = a.id.hashCode.abs() % 90000 + 1000;
        for (int i = 0; i < 7; i++) {
          if (baseId + (i * 100) == alarmSettings.id) {
            match = a;
            break;
          }
        }
        if (match != null) break;
      }
      match ??= appState.alarms.first;

      if (_firingAlarmId == match.id) return;
      _firingAlarmId = match.id;
      debugPrint('🔔 Alarm ringing: ${match.label}');
      onAlarmFire(match);
    });

    _alarmCheckTimer?.cancel();
    _alarmCheckTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      scheduleAlarmNotifications(appState.alarms);
    });

    debugPrint('✅ Foreground alarm check started');
  }

  static void stopForegroundCheck() {
    _ringingSubscription?.cancel();
    _ringingSubscription = null;
    _alarmCheckTimer?.cancel();
    debugPrint('✅ Foreground alarm check stopped');
  }

  // ── Fire ─────────────────────────────────────────────────────────
  static Future<void> fireAlarm(Alarm alarm) async {
    debugPrint('✅ fireAlarm: ${alarm.label}');
  }

  // ── Stop ─────────────────────────────────────────────────────────
  static Future<void> stopCurrentAlarm() async {
    _firingAlarmId = null;
    if (!_isMobile) return;
    final alarms = await alarm_pkg.Alarm.getAlarms();
    for (final a in alarms) {
      await alarm_pkg.Alarm.stop(a.id);
    }
    debugPrint('✅ Alarm stopped');
  }

  static Future<void> stopAlarmById(int id) async {
    if (!_isMobile) return;
    await alarm_pkg.Alarm.stop(id);
    _firingAlarmId = null;
  }

  // ── Snooze (5 min) ───────────────────────────────────────────────
  static Future<void> snoozeCurrentAlarm() async {
    await stopCurrentAlarm();
    if (!_isMobile) return;

    final snoozeTime = DateTime.now().add(const Duration(minutes: 5));
    await alarm_pkg.Alarm.set(
      alarmSettings: alarm_pkg.AlarmSettings(
        id: 9999,
        dateTime: snoozeTime,
        assetAudioPath: AlarmSounds.assetPath('alarm_classic'),
        loopAudio: true,
        vibrate: true,
        warningNotificationOnKill: _isIOS,
        androidFullScreenIntent: true,
        volumeSettings: const alarm_pkg.VolumeSettings.fixed(volume: 0.8),
        notificationSettings: const alarm_pkg.NotificationSettings(
          title: '⏰ Snoozed Alarm',
          body: 'Your alarm is ringing again!',
          stopButton: '⛔ Stop',
          icon: 'notification_icon',
        ),
      ),
    );
    debugPrint('💤 Snoozed 5 min');
  }

  // ── Schedule alarms ──────────────────────────────────────────────
  static Future<void> scheduleAlarmNotifications(List<Alarm> alarms) async {
    if (!_isMobile) return;

    final existingAlarms = await alarm_pkg.Alarm.getAlarms();
    final neededIds = <int>{};
    final now = DateTime.now();

    for (final alarm in alarms) {
      if (!alarm.isActive) continue;
      final anyDaySet = alarm.days.any((d) => d);
      final baseId = alarm.id.hashCode.abs() % 90000 + 1000;

      if (anyDaySet) {
        for (int i = 0; i < 7; i++) {
          if (!alarm.days[i]) continue;
          final id = baseId + (i * 100);
          neededIds.add(id);
          final scheduledDate =
              _nextWeekday(i + 1, alarm.time.hour, alarm.time.minute, now);
          await _setOne(id: id, alarm: alarm, scheduledDate: scheduledDate);
        }
      } else {
        var scheduledDate = DateTime(
            now.year, now.month, now.day, alarm.time.hour, alarm.time.minute);
        if (!scheduledDate.isAfter(now)) {
          scheduledDate = scheduledDate.add(const Duration(days: 1));
        }
        neededIds.add(baseId);
        await _setOne(id: baseId, alarm: alarm, scheduledDate: scheduledDate);
      }

      debugPrint('📅 Scheduled: ${alarm.label} '
          'at ${alarm.time.hour}:${alarm.time.minute.toString().padLeft(2, '0')}');
    }

    // Remove stale alarms
    for (final existing in existingAlarms) {
      if (!neededIds.contains(existing.id) &&
          existing.id != 8888 &&
          existing.id != 9999) {
        await alarm_pkg.Alarm.stop(existing.id);
        debugPrint('🗑️ Removed stale alarm id=${existing.id}');
      }
    }
  }

  static Future<void> _setOne({
    required int id,
    required Alarm alarm,
    required DateTime scheduledDate,
  }) async {
    try {
      await alarm_pkg.Alarm.set(
        alarmSettings: alarm_pkg.AlarmSettings(
          id: id,
          dateTime: scheduledDate,
          assetAudioPath: AlarmSounds.assetPath(alarm.sound),
          loopAudio: true,
          vibrate: true,
          warningNotificationOnKill: _isIOS,
          androidFullScreenIntent: true,
          volumeSettings: const alarm_pkg.VolumeSettings.fixed(volume: 1.0),
          notificationSettings: alarm_pkg.NotificationSettings(
            title: '⏰ ${alarm.label}',
            body: 'Tap to dismiss your alarm.',
            stopButton: '⛔ Stop',
            icon: 'notification_icon',
          ),
        ),
      );
      debugPrint(
          '✅ Set alarm id=$id path=${AlarmSounds.assetPath(alarm.sound)}');
    } catch (e) {
      debugPrint('❌ Schedule error "${alarm.label}": $e');
    }
  }

  static DateTime _nextWeekday(
      int weekday, int hour, int minute, DateTime now) {
    var date = DateTime(now.year, now.month, now.day, hour, minute);
    while (date.weekday != weekday || !date.isAfter(now)) {
      date = date.add(const Duration(days: 1));
    }
    return date;
  }

  // ── Sound preview ────────────────────────────────────────────────
  static Future<void> previewSound(String soundKey) async {
    if (!_isMobile) return;
    try {
      await alarm_pkg.Alarm.set(
        alarmSettings: alarm_pkg.AlarmSettings(
          id: 8888,
          dateTime: DateTime.now().add(const Duration(seconds: 1)),
          assetAudioPath: AlarmSounds.assetPath(soundKey),
          loopAudio: false,
          vibrate: false,
          warningNotificationOnKill: false,
          androidFullScreenIntent: false,
          volumeSettings: const alarm_pkg.VolumeSettings.fixed(volume: 1.0),
          notificationSettings: const alarm_pkg.NotificationSettings(
            title: 'Sound Preview',
            body: 'Previewing alarm sound',
            stopButton: 'Stop',
            icon: 'notification_icon',
          ),
        ),
      );
      debugPrint('🔊 Previewing: $soundKey');
    } catch (e) {
      debugPrint('❌ Preview error: $e');
    }
  }

  static Future<void> stopPreview() async {
    if (!_isMobile) return;
    await alarm_pkg.Alarm.stop(8888);
    debugPrint('🔇 Preview stopped');
  }

  static void clearFiringState() => _firingAlarmId = null;
}
