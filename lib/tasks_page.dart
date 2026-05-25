import 'package:flutter/material.dart';
import '../app_state.dart';

/// TASKS PAGE
////////////////////////////////////////////////

class TasksPage extends StatefulWidget {
  final AppState appState;
  const TasksPage({super.key, required this.appState});

  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  String search = '';
  String filterPriority = 'all';

  Color priorityColor(String p) {
    return switch (p) {
      'high' => Colors.red,
      'medium' => Colors.orange,
      _ => Colors.green,
    };
  }

  void openTaskEditor({Task? task}) {
    final ctrl = TextEditingController(text: task?.title ?? '');
    String priority = task?.priority ?? 'medium';
    DateTime? dueDate = task?.dueDate;
    bool submitted = false; // guard against double-submit

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
            left: 16,
            right: 16,
            top: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                task == null ? "New Task" : "Edit Task",
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                decoration: InputDecoration(
                  hintText: "Task title",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                "Priority",
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'low',
                    label: Text('Low'),
                    icon: Icon(Icons.arrow_downward, color: Colors.green),
                  ),
                  ButtonSegment(
                    value: 'medium',
                    label: Text('Medium'),
                    icon: Icon(Icons.remove, color: Colors.orange),
                  ),
                  ButtonSegment(
                    value: 'high',
                    label: Text('High'),
                    icon: Icon(Icons.arrow_upward, color: Colors.red),
                  ),
                ],
                selected: {priority},
                onSelectionChanged: (v) => setModal(() => priority = v.first),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text(
                    "Due Date:",
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(width: 12),
                  TextButton.icon(
                    icon: const Icon(Icons.calendar_today, size: 16),
                    label: Text(
                      dueDate == null
                          ? "Pick a date"
                          : "${dueDate!.day}/${dueDate!.month}/${dueDate!.year}",
                    ),
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: dueDate ?? DateTime.now(),
                        firstDate: DateTime.now().subtract(
                          const Duration(days: 365),
                        ),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (picked != null) setModal(() => dueDate = picked);
                    },
                  ),
                  if (dueDate != null)
                    IconButton(
                      icon: const Icon(Icons.clear, size: 16),
                      onPressed: () => setModal(() => dueDate = null),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.save),
                  label: const Text("Save Task"),
                  onPressed: () {
                    if (submitted) return;
                    if (ctrl.text.trim().isEmpty) return;
                    submitted = true;
                    if (task == null) {
                      widget.appState.addTask(
                        Task(
                          id: DateTime.now().millisecondsSinceEpoch.toString(),
                          title: ctrl.text.trim(),
                          priority: priority,
                          dueDate: dueDate,
                        ),
                      );
                    } else {
                      widget.appState.updateTask(
                        Task(
                          id: task.id,
                          title: ctrl.text.trim(),
                          done: task.done,
                          priority: priority,
                          dueDate: dueDate,
                        ),
                      );
                    }
                    Navigator.pop(ctx);
                  },
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.appState,
      builder: (context, _) {
        final allTasks = widget.appState.tasks;
        final overdue = allTasks.where((t) => t.isOverdue).length;
        final filtered = allTasks.where((t) {
          final matchSearch = t.title.toLowerCase().contains(
                search.toLowerCase(),
              );
          final matchPriority =
              filterPriority == 'all' || t.priority == filterPriority;
          return matchSearch && matchPriority;
        }).toList()
          ..sort((a, b) {
            if (a.done != b.done) return a.done ? 1 : -1;
            if (a.isOverdue && !b.isOverdue) return -1;
            if (!a.isOverdue && b.isOverdue) return 1;
            const order = {'high': 0, 'medium': 1, 'low': 2};
            return (order[a.priority] ?? 1).compareTo(order[b.priority] ?? 1);
          });

        final pending = filtered.where((t) => !t.done).length;
        final completed = filtered.where((t) => t.done).length;

        return Scaffold(
          appBar: AppBar(
            title: const Text(
              "Tasks",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            actions: [
              if (completed > 0)
                TextButton.icon(
                  icon: const Icon(Icons.delete_sweep, size: 18),
                  label: const Text("Clear done"),
                  onPressed: () => widget.appState.deleteCompletedTasks(),
                ),
            ],
          ),
          body: Column(
            children: [
              Container(
                margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _StatChip(
                        label: "Pending",
                        value: "$pending",
                        color: Colors.orange),
                    _StatChip(
                        label: "Done",
                        value: "$completed",
                        color: Colors.green),
                    _StatChip(
                        label: "Overdue", value: "$overdue", color: Colors.red),
                  ],
                ),
              ),
              if (overdue > 0)
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber,
                          color: Colors.red, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        "$overdue task${overdue > 1 ? 's' : ''} overdue!",
                        style: const TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                child: TextField(
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: "Search tasks...",
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    filled: true,
                  ),
                  onChanged: (v) => setState(() => search = v),
                ),
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: ['all', 'high', 'medium', 'low']
                        .map(
                          (p) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: FilterChip(
                              label: Text(p[0].toUpperCase() + p.substring(1)),
                              selected: filterPriority == p,
                              onSelected: (_) =>
                                  setState(() => filterPriority = p),
                              selectedColor: p == 'all'
                                  ? Colors.deepPurple.shade100
                                  // ignore: deprecated_member_use
                                  : priorityColor(p).withOpacity(0.2),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ),
              if (filtered.isEmpty)
                const Expanded(
                  child: Center(
                    child: Text(
                      "No tasks found.",
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                )
              else
                Expanded(
                  child: ListView.builder(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    itemCount: filtered.length,
                    itemBuilder: (ctx, i) {
                      final task = filtered[i];
                      return Dismissible(
                        key: Key(task.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        onDismissed: (_) => widget.appState.deleteTask(task.id),
                        child: Card(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: task.isOverdue
                                ? const BorderSide(
                                    color: Colors.red, width: 1.5)
                                : BorderSide.none,
                          ),
                          color: task.isOverdue ? Colors.red.shade50 : null,
                          child: ListTile(
                            leading: Checkbox(
                              value: task.done,
                              onChanged: (_) =>
                                  widget.appState.toggleTask(task.id),
                            ),
                            title: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    task.title,
                                    style: TextStyle(
                                      decoration: task.done
                                          ? TextDecoration.lineThrough
                                          : null,
                                      color: task.done
                                          ? Colors.grey
                                          : task.isOverdue
                                              ? Colors.red.shade700
                                              : null,
                                    ),
                                  ),
                                ),
                                if (task.isOverdue)
                                  const Padding(
                                    padding: EdgeInsets.only(left: 4),
                                    child: Icon(
                                      Icons.warning_amber,
                                      size: 14,
                                      color: Colors.red,
                                    ),
                                  ),
                              ],
                            ),
                            subtitle: task.dueDate != null
                                ? Text(
                                    "${task.isOverdue ? 'Due was' : 'Due'}: ${task.dueDate!.day}/${task.dueDate!.month}/${task.dueDate!.year}",
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: task.isOverdue ? Colors.red : null,
                                    ),
                                  )
                                : null,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: priorityColor(task.priority),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                IconButton(
                                  icon:
                                      const Icon(Icons.edit_outlined, size: 18),
                                  onPressed: () => openTaskEditor(task: task),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => openTaskEditor(),
            icon: const Icon(Icons.add),
            label: const Text("New Task"),
          ),
        );
      },
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _StatChip(
      {required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
              fontSize: 22, fontWeight: FontWeight.bold, color: color),
        ),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }
}
