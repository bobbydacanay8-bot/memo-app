import 'package:flutter/material.dart';
import 'app_state.dart';
import 'alarm_service.dart';

class AlarmPage extends StatefulWidget {
  final AppState appState;
  const AlarmPage({super.key, required this.appState});

  @override
  State<AlarmPage> createState() => _AlarmPageState();
}

class _AlarmPageState extends State<AlarmPage> {
  static const List<String> _dayNames = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun'
  ];

  void _openAlarmEditor({Alarm? alarm}) {
    final labelCtrl = TextEditingController(text: alarm?.label ?? 'Alarm');
    TimeOfDay selectedTime = alarm?.time ?? TimeOfDay.now();
    List<bool> days = List.from(alarm?.days ?? List.filled(7, false));
    String selectedSound = alarm?.sound ?? 'alarm_classic';
    bool isActive = alarm?.isActive ?? true;
    String? previewingSound;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
            left: 20,
            right: 20,
            top: 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    Text(
                      alarm == null ? 'New Alarm' : 'Edit Alarm',
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        AlarmService.stopPreview();
                        Navigator.pop(ctx);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Time picker
                GestureDetector(
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: ctx,
                      initialTime: selectedTime,
                    );
                    if (picked != null) setModal(() => selectedTime = picked);
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        vertical: 20, horizontal: 24),
                    decoration: BoxDecoration(
                      // ignore: deprecated_member_use
                      color: const Color(0xFFFF9F0A).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          // ignore: deprecated_member_use
                          color: const Color(0xFFFF9F0A).withOpacity(0.4)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _formatTime(selectedTime),
                          style: const TextStyle(
                            fontSize: 52,
                            fontWeight: FontWeight.w200,
                            letterSpacing: -2,
                            color: Color(0xFFFF9F0A),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              selectedTime.period == DayPeriod.am ? 'AM' : 'PM',
                              style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFFFF9F0A)),
                            ),
                            const Icon(Icons.edit,
                                size: 14, color: Color(0xFFFF9F0A)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Label
                TextField(
                  controller: labelCtrl,
                  decoration: InputDecoration(
                    labelText: 'Label',
                    prefixIcon: const Icon(Icons.label_outline),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 16),

                // Repeat days
                const Text('Repeat',
                    style:
                        TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(7, (i) {
                    return GestureDetector(
                      onTap: () => setModal(() => days[i] = !days[i]),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: days[i]
                              ? const Color(0xFFFF9F0A)
                              // ignore: deprecated_member_use
                              : Colors.grey.withOpacity(0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            _dayNames[i],
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: days[i] ? Colors.white : Colors.grey,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 16),

                // Sound picker
                const Text('Sound',
                    style:
                        TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                const SizedBox(height: 8),
                ...AlarmSounds.keys.map((key) {
                  final label = AlarmSounds.labels[key] ?? key;
                  final isSelected = selectedSound == key;
                  final isPreviewing = previewingSound == key;

                  return GestureDetector(
                    onTap: () async {
                      setModal(() {
                        selectedSound = key;
                        previewingSound = key;
                      });
                      await AlarmService.stopPreview();
                      await AlarmService.previewSound(key);
                      await Future.delayed(const Duration(seconds: 5));
                      await AlarmService.stopPreview();
                      if (ctx.mounted) setModal(() => previewingSound = null);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: isSelected
                            // ignore: deprecated_member_use
                            ? const Color(0xFFFF9F0A).withOpacity(0.12)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? const Color(0xFFFF9F0A)
                              // ignore: deprecated_member_use
                              : Colors.grey.withOpacity(0.2),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isPreviewing ? Icons.volume_up : Icons.music_note,
                            color: isSelected
                                ? const Color(0xFFFF9F0A)
                                : Colors.grey,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            label,
                            style: TextStyle(
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                              color:
                                  isSelected ? const Color(0xFFFF9F0A) : null,
                            ),
                          ),
                          const Spacer(),
                          if (isSelected)
                            const Icon(Icons.check,
                                color: Color(0xFFFF9F0A), size: 18),
                        ],
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 16),

                // Active toggle
                Row(
                  children: [
                    const Text('Active',
                        style: TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 15)),
                    const Spacer(),
                    Switch(
                      value: isActive,
                      activeThumbColor: const Color(0xFFFF9F0A),
                      onChanged: (v) => setModal(() => isActive = v),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Save button
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFF9F0A),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                    ),
                    icon: const Icon(Icons.alarm_add),
                    label: Text(
                      alarm == null ? 'Set Alarm' : 'Update Alarm',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                    onPressed: () async {
                      await AlarmService.stopPreview();

                      final newAlarm = Alarm(
                        id: alarm?.id ??
                            DateTime.now().millisecondsSinceEpoch.toString(),
                        label: labelCtrl.text.trim().isEmpty
                            ? 'Alarm'
                            : labelCtrl.text.trim(),
                        time: selectedTime,
                        days: days,
                        isActive: isActive,
                        sound: selectedSound,
                      );

                      if (alarm == null) {
                        widget.appState.addAlarm(newAlarm);
                      } else {
                        widget.appState.deleteAlarm(alarm.id);
                        widget.appState.addAlarm(newAlarm);
                      }

                      // ✅ Reschedule background notifications
                      await AlarmService.scheduleAlarmNotifications(
                          widget.appState.alarms);

                      if (ctx.mounted) Navigator.pop(ctx);

                      if (mounted) {
                        final h = selectedTime.hourOfPeriod == 0
                            ? 12
                            : selectedTime.hourOfPeriod;
                        final m =
                            selectedTime.minute.toString().padLeft(2, '0');
                        final period =
                            selectedTime.period == DayPeriod.am ? 'AM' : 'PM';
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('⏰ Alarm set for $h:$m $period'),
                            backgroundColor: const Color(0xFFFF9F0A),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    },
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatTime(TimeOfDay t) {
    final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.appState,
      builder: (context, _) {
        final alarms = widget.appState.alarms;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Alarms',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          body: alarms.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.alarm_off,
                          size: 72, color: Colors.grey.shade300),
                      const SizedBox(height: 16),
                      const Text('No alarms set',
                          style: TextStyle(
                              fontSize: 20, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      Text('Tap + to add your first alarm',
                          style: TextStyle(color: Colors.grey.shade500)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: alarms.length,
                  itemBuilder: (ctx, i) {
                    final alarm = alarms[i];
                    return Dismissible(
                      key: Key(alarm.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      onDismissed: (_) async {
                        widget.appState.deleteAlarm(alarm.id);
                        // ✅ Reschedule after delete
                        await AlarmService.scheduleAlarmNotifications(
                            widget.appState.alarms);
                      },
                      child: GestureDetector(
                        onTap: () => _openAlarmEditor(alarm: alarm),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 16),
                          decoration: BoxDecoration(
                            color: alarm.isActive
                                // ignore: deprecated_member_use
                                ? const Color(0xFFFF9F0A).withOpacity(0.08)
                                : Theme.of(context).cardColor,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: alarm.isActive
                                  // ignore: deprecated_member_use
                                  ? const Color(0xFFFF9F0A).withOpacity(0.3)
                                  // ignore: deprecated_member_use
                                  : Colors.grey.withOpacity(0.2),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      alarm.amPmString,
                                      style: TextStyle(
                                        fontSize: 36,
                                        fontWeight: FontWeight.w300,
                                        letterSpacing: -1,
                                        color:
                                            alarm.isActive ? null : Colors.grey,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      alarm.label,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w500,
                                        color:
                                            alarm.isActive ? null : Colors.grey,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Icon(Icons.music_note,
                                            size: 12,
                                            color: Colors.grey.shade500),
                                        const SizedBox(width: 4),
                                        Text(
                                          AlarmSounds.labels[alarm.sound] ??
                                              '🔔 Classic',
                                          style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey.shade500),
                                        ),
                                        const SizedBox(width: 10),
                                        Text(
                                          alarm.daysString,
                                          style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey.shade500),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              Switch(
                                value: alarm.isActive,
                                activeThumbColor: const Color(0xFFFF9F0A),
                                onChanged: (_) async {
                                  widget.appState.toggleAlarm(alarm.id);
                                  // ✅ Reschedule after toggle
                                  await AlarmService.scheduleAlarmNotifications(
                                      widget.appState.alarms);
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openAlarmEditor(),
            backgroundColor: const Color(0xFFFF9F0A),
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add_alarm),
            label: const Text('New Alarm'),
          ),
        );
      },
    );
  }
}
