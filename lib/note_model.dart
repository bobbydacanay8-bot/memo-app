import 'package:flutter/material.dart';

class Note {
  String id;
  String title;
  String content;
  String folderId;
  Color color;
  DateTime createdAt;
  bool isPinned;
  bool isLocked;
  List<String> tags;
  DateTime? reminder;

  Note({
    required this.id,
    required this.title,
    this.content = '',
    this.folderId = '',
    this.color = Colors.white,
    required this.createdAt,
    this.isPinned = false,
    this.isLocked = false,
    this.tags = const [],
    this.reminder,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'content': content,
        'folderId': folderId,
        // ignore: deprecated_member_use
        'color': color.value,
        'createdAt': createdAt.toIso8601String(),
        'isPinned': isPinned,
        'isLocked': isLocked,
        'tags': tags,
        'reminder': reminder?.toIso8601String(),
      };

  factory Note.fromJson(Map<String, dynamic> j) => Note(
        id: j['id'],
        title: j['title'],
        content: j['content'] ?? '',
        folderId: j['folderId'] ?? '',
        // ignore: deprecated_member_use
        color: Color(j['color'] ?? Colors.white.value),
        createdAt: DateTime.parse(j['createdAt']),
        isPinned: j['isPinned'] ?? false,
        isLocked: j['isLocked'] ?? false,
        tags: List<String>.from(j['tags'] ?? []),
        reminder: j['reminder'] != null ? DateTime.parse(j['reminder']) : null,
      );
}
