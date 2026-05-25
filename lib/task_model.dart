class Task {
  String id;
  String title;
  bool done;
  String priority;
  DateTime? dueDate;

  Task({
    required this.id,
    required this.title,
    this.done = false,
    this.priority = 'medium',
    this.dueDate,
  });

  bool get isOverdue =>
      !done && dueDate != null && dueDate!.isBefore(DateTime.now());

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'done': done,
        'priority': priority,
        'dueDate': dueDate?.toIso8601String(),
      };

  factory Task.fromJson(Map<String, dynamic> j) => Task(
        id: j['id'],
        title: j['title'],
        done: j['done'] ?? false,
        priority: j['priority'] ?? 'medium',
        dueDate: j['dueDate'] != null ? DateTime.parse(j['dueDate']) : null,
      );
}
