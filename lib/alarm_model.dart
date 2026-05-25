import 'package:flutter/material.dart';

class Alarm {
  String id;
  String label;
  TimeOfDay time;
  List<bool> days;
  bool isActive;
  String sound;

  Alarm({
    required this.id,
    required this.label,
    required this.time,
    List<bool>? days,
    this.isActive = true,
    this.sound = 'alarm_classic',
  }) : days = days ?? List.filled(7, false);

  String get amPmString {
    final h = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final m = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$h:$m $period';
  }

  String get daysString {
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final active = <String>[];
    for (int i = 0; i < 7; i++) {
      if (days[i]) active.add(names[i]);
    }
    if (active.isEmpty) return 'Once';
    if (active.length == 7) return 'Every day';
    if (active.length == 5 && !days[5] && !days[6]) return 'Weekdays';
    if (active.length == 2 && days[5] && days[6]) return 'Weekends';
    return active.join(', ');
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'hour': time.hour,
        'minute': time.minute,
        'days': days,
        'isActive': isActive,
        'sound': sound,
      };

  factory Alarm.fromJson(Map<String, dynamic> j) => Alarm(
        id: j['id'],
        label: j['label'] ?? 'Alarm',
        time: TimeOfDay(hour: j['hour'] ?? 8, minute: j['minute'] ?? 0),
        days: List<bool>.from(j['days'] ?? List.filled(7, false)),
        isActive: j['isActive'] ?? true,
        sound: j['sound'] ?? 'alarm_classic',
      );
}
