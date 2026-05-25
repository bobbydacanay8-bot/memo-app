import 'package:flutter/material.dart';

class Habit {
  String id;
  String name;
  String emoji;
  List<DateTime> completedDates;
  Color color;

  Habit({
    required this.id,
    required this.name,
    this.emoji = 'star',
    this.completedDates = const [],
    this.color = Colors.teal,
  });

  bool isCompletedToday() {
    final today = DateTime.now();
    return completedDates.any((d) =>
        d.year == today.year && d.month == today.month && d.day == today.day);
  }

  int get currentStreak {
    if (completedDates.isEmpty) return 0;
    final sorted = [...completedDates]..sort((a, b) => b.compareTo(a));
    int streak = 0;
    DateTime check = DateTime.now();
    for (int i = 0; i <= 365; i++) {
      final day = DateTime(check.year, check.month, check.day - i);
      if (sorted.any((d) =>
          d.year == day.year && d.month == day.month && d.day == day.day)) {
        streak++;
        // ignore: curly_braces_in_flow_control_structures
      } else if (i > 0) break;
    }
    return streak;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'emoji': emoji,
        // ignore: deprecated_member_use
        'color': color.value,
        'completedDates':
            completedDates.map((d) => d.toIso8601String()).toList(),
      };

  factory Habit.fromJson(Map<String, dynamic> j) => Habit(
        id: j['id'],
        name: j['name'],
        emoji: j['emoji'] ?? 'star',
        // ignore: deprecated_member_use
        color: Color(j['color'] ?? Colors.teal.value),
        completedDates: (j['completedDates'] as List? ?? [])
            .map((d) => DateTime.parse(d))
            .toList(),
      );
}
