import 'package:flutter/material.dart';
import '../app_state.dart';

/// HABITS PAGE
////////////////////////////////////////////////

class HabitsPage extends StatefulWidget {
  final AppState appState;
  const HabitsPage({super.key, required this.appState});

  @override
  State<HabitsPage> createState() => _HabitsPageState();
}

class _HabitsPageState extends State<HabitsPage> {
  static const List<Color> habitColors = [
    Colors.teal,
    Colors.indigo,
    Colors.orange,
    Colors.pink,
    Colors.green,
    Colors.purple,
  ];

  void addHabit() {
    final ctrl = TextEditingController();
    String emoji = 'star';
    Color selectedColor = Colors.teal;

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
              const Text(
                "New Habit",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                decoration: InputDecoration(
                  hintText: "Habit name (e.g. Drink 8 glasses of water)",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                "Color",
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Row(
                children: habitColors
                    .map(
                      (c) => GestureDetector(
                        onTap: () => setModal(() => selectedColor = c),
                        child: Container(
                          margin: const EdgeInsets.only(right: 8),
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: selectedColor == c
                                  ? Colors.black
                                  : Colors.transparent,
                              width: 2.5,
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text("Add Habit"),
                  onPressed: () {
                    if (ctrl.text.trim().isEmpty) return;
                    widget.appState.addHabit(
                      Habit(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        name: ctrl.text.trim(),
                        emoji: emoji,
                        color: selectedColor,
                        completedDates: [],
                      ),
                    );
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

  Widget _weekGrid(Habit habit) {
    final today = DateTime.now();
    return Row(
      children: List.generate(7, (i) {
        final day = DateTime(today.year, today.month, today.day - (6 - i));
        final done = habit.completedDates.any(
          (d) => d.year == day.year && d.month == day.month && d.day == day.day,
        );
        final isToday = i == 6;
        return Padding(
          padding: const EdgeInsets.only(right: 4),
          child: Tooltip(
            message: "${day.day}/${day.month}",
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                // ignore: deprecated_member_use
                color: done ? habit.color : Colors.grey.withOpacity(0.15),
                borderRadius: BorderRadius.circular(5),
                border:
                    isToday ? Border.all(color: habit.color, width: 2) : null,
              ),
              child: done
                  ? const Icon(Icons.check, size: 12, color: Colors.white)
                  : null,
            ),
          ),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.appState,
      builder: (context, _) {
        final habits = widget.appState.habits;
        final doneToday = habits.where((h) => h.isCompletedToday()).length;
        final today = DateTime.now();

        return Scaffold(
          appBar: AppBar(
            title: const Text(
              "Habits",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          body: Column(
            children: [
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.teal.shade400, Colors.teal.shade700],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "${today.day}/${today.month}/${today.year}",
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      habits.isEmpty
                          ? "No habits yet!"
                          : doneToday == habits.length
                              ? "All done for today!"
                              : "$doneToday / ${habits.length} habits done",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (habits.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: habits.isEmpty ? 0 : doneToday / habits.length,
                          backgroundColor: Colors.white24,
                          valueColor:
                              const AlwaysStoppedAnimation<Color>(Colors.white),
                          minHeight: 8,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (habits.isEmpty)
                const Expanded(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.loop, size: 64, color: Colors.grey),
                        SizedBox(height: 12),
                        Text(
                          "No habits yet.\nTap + to start building a streak!",
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                )
              else
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: habits.length,
                    itemBuilder: (ctx, i) {
                      final habit = habits[i];
                      final done = habit.isCompletedToday();
                      final streak = habit.currentStreak;

                      return Dismissible(
                        key: Key(habit.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        onDismissed: (_) =>
                            widget.appState.deleteHabit(habit.id),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: done
                                // ignore: deprecated_member_use
                                ? habit.color.withOpacity(0.1)
                                : Theme.of(context).cardColor,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: done
                                  ? habit.color
                                  // ignore: deprecated_member_use
                                  : Colors.grey.withOpacity(0.2),
                              width: done ? 1.5 : 1,
                            ),
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            leading: GestureDetector(
                              onTap: () =>
                                  widget.appState.toggleHabitToday(habit.id),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: done
                                      ? habit.color
                                      // ignore: deprecated_member_use
                                      : habit.color.withOpacity(0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Icon(
                                    done ? Icons.check : Icons.loop,
                                    size: done ? 22 : 20,
                                    color: done ? Colors.white : habit.color,
                                  ),
                                ),
                              ),
                            ),
                            title: Text(
                              habit.name,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                decoration:
                                    done ? TextDecoration.lineThrough : null,
                                color: done ? Colors.grey : null,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 6),
                                _weekGrid(habit),
                                const SizedBox(height: 4),
                                Text(
                                  streak > 0
                                      ? "$streak day streak"
                                      : "Start your streak today!",
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: streak > 0
                                        ? Colors.orange
                                        : Colors.grey,
                                    fontWeight: streak > 0
                                        ? FontWeight.w600
                                        : FontWeight.normal,
                                  ),
                                ),
                              ],
                            ),
                            trailing: done
                                ? Icon(Icons.check_circle,
                                    color: habit.color, size: 28)
                                : Icon(Icons.radio_button_unchecked,
                                    color: Colors.grey.shade400, size: 28),
                            onTap: () =>
                                widget.appState.toggleHabitToday(habit.id),
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: addHabit,
            icon: const Icon(Icons.add),
            label: const Text("New Habit"),
          ),
        );
      },
    );
  }
}
