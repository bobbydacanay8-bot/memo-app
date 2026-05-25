import 'package:flutter/material.dart';

class Folder {
  String id;
  String name;
  Color color;

  Folder({
    required this.id,
    required this.name,
    this.color = Colors.deepPurple,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        // ignore: deprecated_member_use
        'color': color.value,
      };

  factory Folder.fromJson(Map<String, dynamic> j) => Folder(
        id: j['id'],
        name: j['name'],
        // ignore: deprecated_member_use
        color: Color(j['color'] ?? Colors.deepPurple.value),
      );
}
