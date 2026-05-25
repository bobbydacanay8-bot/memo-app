import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import '../app_state.dart';
import 'folder_page.dart';

////////////////////////////////////////////////
/// NOTES PAGE  (Apple Notes style)
/// Changes vs original:
///  • Top bar "Folders" button is now a full responsive
///    horizontal scrollable folder chip strip.
///  • Tapping a folder chip filters notes to that folder.
///  • An "All" chip resets the filter.
///  • The strip hides gracefully when there are no folders.
///  • Folder chips show a colored dot + note count badge.
////////////////////////////////////////////////

class NotesPage extends StatefulWidget {
  final AppState appState;
  const NotesPage({super.key, required this.appState});

  @override
  State<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends State<NotesPage> {
  String search = '';
  String? filterTag;

  /// null  → show all notes (no folder filter)
  /// ''    → show notes with no folder
  /// <id>  → show notes in that folder
  String? _filterFolderId; // null = All

  bool _speedDialOpen = false;
  Timer? _reminderTimer;
  final ScrollController _scrollController = ScrollController();
  bool _showLargeTitle = true;

  @override
  void initState() {
    super.initState();
    _reminderTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _checkReminders();
    });
    _scrollController.addListener(() {
      final showLarge = _scrollController.offset < 60;
      if (showLarge != _showLargeTitle) {
        setState(() => _showLargeTitle = showLarge);
      }
    });
  }

  @override
  void dispose() {
    _reminderTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _checkReminders() {
    final now = DateTime.now();
    for (final note in widget.appState.notes) {
      if (note.reminder == null) continue;
      final r = note.reminder!;
      if (r.year == now.year &&
          r.month == now.month &&
          r.day == now.day &&
          r.hour == now.hour &&
          r.minute == now.minute) {
        _showReminderDialog(note);
      }
    }
  }

  void _showReminderDialog(Note note) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.alarm, color: Color(0xFFFF9F0A)),
            SizedBox(width: 8),
            Text("Reminder"),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              note.title,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            if (note.content.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                note.content,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.grey),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Dismiss"),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.edit, size: 16),
            label: const Text("Open Note"),
            onPressed: () {
              Navigator.pop(context);
              openNoteEditor(note: note);
            },
          ),
        ],
      ),
    );
  }

  static const List<Color> noteColors = [
    Colors.white,
    Color(0xFFFFF9C4),
    Color(0xFFB2EBF2),
    Color(0xFFF8BBD0),
    Color(0xFFDCEDC8),
    Color(0xFFE1BEE7),
  ];

  Future<bool> _verifyPin(BuildContext context) async {
    final ctrl = TextEditingController();
    bool? result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.lock, color: Color(0xFFFF9F0A)),
            SizedBox(width: 8),
            Text("Enter PIN"),
          ],
        ),
        content: TextField(
          controller: ctrl,
          obscureText: true,
          keyboardType: TextInputType.number,
          maxLength: 6,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: "PIN",
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context, ctrl.text == widget.appState.notePin);
            },
            child: const Text("Unlock"),
          ),
        ],
      ),
    );
    return result == true;
  }

  void openNoteEditor({Note? note}) {
    final titleCtrl = TextEditingController(text: note?.title ?? '');
    final contentCtrl = TextEditingController(text: note?.content ?? '');
    final tagCtrl = TextEditingController();
    Color selectedColor = note?.color ?? Colors.white;
    String selectedFolder = note?.folderId ?? '';
    List<String> selectedTags = List.from(note?.tags ?? []);
    DateTime? selectedReminder = note?.reminder;
    String? currentNoteId = note?.id;

    void autoSave() {
      if (titleCtrl.text.trim().isEmpty) return;
      if (currentNoteId == null) {
        currentNoteId = DateTime.now().millisecondsSinceEpoch.toString();
        widget.appState.addNote(
          Note(
            id: currentNoteId!,
            title: titleCtrl.text.trim(),
            content: contentCtrl.text.trim(),
            color: selectedColor,
            folderId: selectedFolder,
            createdAt: DateTime.now(),
            tags: selectedTags,
            reminder: selectedReminder,
          ),
        );
      } else {
        widget.appState.updateNote(
          Note(
            id: currentNoteId!,
            title: titleCtrl.text.trim().isEmpty
                ? 'Untitled'
                : titleCtrl.text.trim(),
            content: contentCtrl.text.trim(),
            color: selectedColor,
            folderId: selectedFolder,
            createdAt: note?.createdAt ?? DateTime.now(),
            isPinned: note?.isPinned ?? false,
            isLocked: note?.isLocked ?? false,
            tags: selectedTags,
            reminder: selectedReminder,
          ),
        );
      }
    }

    titleCtrl.addListener(autoSave);
    contentCtrl.addListener(autoSave);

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
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      note == null ? "New Note" : "Edit Note",
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.cloud_done, size: 14, color: Colors.green),
                    const Text(
                      " Auto-saving",
                      style: TextStyle(fontSize: 11, color: Colors.green),
                    ),
                    const Spacer(),
                    if (note != null)
                      IconButton(
                        icon: Icon(
                          Icons.share_outlined,
                          color: Theme.of(ctx).colorScheme.primary,
                        ),
                        tooltip: "Copy to clipboard",
                        onPressed: () {
                          Clipboard.setData(
                            ClipboardData(
                              text: "${note.title}\n\n${note.content}",
                            ),
                          );
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            const SnackBar(
                              content: Text("Note copied to clipboard!"),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        },
                      ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: titleCtrl,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: const InputDecoration(
                    hintText: "Title",
                    border: InputBorder.none,
                  ),
                ),
                const Divider(),
                TextField(
                  controller: contentCtrl,
                  maxLines: 6,
                  decoration: const InputDecoration(
                    hintText: "Write something...",
                    border: InputBorder.none,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  "Tags",
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    ...selectedTags.map(
                      (tag) => Chip(
                        label: Text("#$tag"),
                        deleteIcon: const Icon(Icons.close, size: 14),
                        onDeleted: () =>
                            setModal(() => selectedTags.remove(tag)),
                        backgroundColor:
                            Theme.of(ctx).colorScheme.primaryContainer,
                        labelStyle: TextStyle(
                          color: Theme.of(ctx).colorScheme.onPrimaryContainer,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    ...widget.appState.allTags
                        .where((t) => !selectedTags.contains(t))
                        .map(
                          (tag) => ActionChip(
                            label: Text("#$tag"),
                            avatar: const Icon(Icons.add, size: 14),
                            onPressed: () =>
                                setModal(() => selectedTags.add(tag)),
                            backgroundColor: Colors.grey.shade200,
                            labelStyle: const TextStyle(fontSize: 12),
                          ),
                        ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: tagCtrl,
                        decoration: InputDecoration(
                          hintText: "New tag...",
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                        onSubmitted: (v) {
                          final trimmed = v.trim().replaceAll(' ', '_');
                          if (trimmed.isNotEmpty &&
                              !selectedTags.contains(trimmed)) {
                            setModal(() {
                              selectedTags.add(trimmed);
                              tagCtrl.clear();
                            });
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      icon: const Icon(Icons.add),
                      onPressed: () {
                        final trimmed =
                            tagCtrl.text.trim().replaceAll(' ', '_');
                        if (trimmed.isNotEmpty &&
                            !selectedTags.contains(trimmed)) {
                          setModal(() {
                            selectedTags.add(trimmed);
                            tagCtrl.clear();
                          });
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  "Color",
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Row(
                  children: noteColors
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
                                    ? const Color(0xFFFF9F0A)
                                    : Colors.grey.shade300,
                                width: selectedColor == c ? 3 : 1,
                              ),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 12),
                if (widget.appState.folders.isNotEmpty) ...[
                  const Text(
                    "Folder",
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue:
                        selectedFolder.isEmpty ? null : selectedFolder,
                    hint: const Text("No folder"),
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: '',
                        child: Text("No folder"),
                      ),
                      ...widget.appState.folders.map(
                        (f) => DropdownMenuItem(
                          value: f.id,
                          child: Text(f.name),
                        ),
                      ),
                    ],
                    onChanged: (v) => setModal(() => selectedFolder = v ?? ''),
                  ),
                  const SizedBox(height: 12),
                ],
                const Text(
                  "Reminder",
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    leading: Icon(
                      selectedReminder != null
                          ? Icons.alarm_on
                          : Icons.alarm_add,
                      color: selectedReminder != null
                          ? const Color(0xFFFF9F0A)
                          : Colors.grey,
                    ),
                    title: Text(
                      selectedReminder != null
                          ? "${selectedReminder!.day}/${selectedReminder!.month}/${selectedReminder!.year}  ${selectedReminder!.hour.toString().padLeft(2, '0')}:${selectedReminder!.minute.toString().padLeft(2, '0')}"
                          : "Set a reminder",
                      style: TextStyle(
                        color: selectedReminder != null
                            ? const Color(0xFFFF9F0A)
                            : Colors.grey,
                        fontWeight: selectedReminder != null
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),
                    trailing: selectedReminder != null
                        ? IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () =>
                                setModal(() => selectedReminder = null),
                          )
                        : null,
                    onTap: () async {
                      final date = await showDatePicker(
                        context: ctx,
                        initialDate: selectedReminder ?? DateTime.now(),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (date == null) return;
                      final time = await showTimePicker(
                        // ignore: use_build_context_synchronously
                        context: ctx,
                        initialTime: selectedReminder != null
                            ? TimeOfDay(
                                hour: selectedReminder!.hour,
                                minute: selectedReminder!.minute,
                              )
                            : TimeOfDay.now(),
                      );
                      if (time == null) return;
                      setModal(() {
                        selectedReminder = DateTime(
                          date.year,
                          date.month,
                          date.day,
                          time.hour,
                          time.minute,
                        );
                      });
                      autoSave();
                    },
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.save),
                    label: const Text("Save Note"),
                    onPressed: () {
                      if (titleCtrl.text.trim().isEmpty) return;
                      if (currentNoteId != null) {
                        widget.appState.updateNote(
                          Note(
                            id: currentNoteId!,
                            title: titleCtrl.text.trim(),
                            content: contentCtrl.text.trim(),
                            color: selectedColor,
                            folderId: selectedFolder,
                            createdAt: note?.createdAt ?? DateTime.now(),
                            isPinned: note?.isPinned ?? false,
                            isLocked: note?.isLocked ?? false,
                            tags: selectedTags,
                            reminder: selectedReminder,
                          ),
                        );
                      } else {
                        final newId =
                            DateTime.now().millisecondsSinceEpoch.toString();
                        widget.appState.addNote(
                          Note(
                            id: newId,
                            title: titleCtrl.text.trim(),
                            content: contentCtrl.text.trim(),
                            color: selectedColor,
                            folderId: selectedFolder,
                            createdAt: DateTime.now(),
                            tags: selectedTags,
                            reminder: selectedReminder,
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
      ),
    );
  }

  // ── Group notes ───────────────────────────────────────────────────────────
  Map<String, List<Note>> _groupNotes(List<Note> notes) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final sevenDaysAgo = today.subtract(const Duration(days: 7));
    final thirtyDaysAgo = today.subtract(const Duration(days: 30));

    final Map<String, List<Note>> groups = {
      'Pinned': [],
      'Today': [],
      'Yesterday': [],
      'Previous 7 Days': [],
      'Previous 30 Days': [],
      'Older': [],
    };

    for (final note in notes) {
      if (note.isPinned) {
        groups['Pinned']!.add(note);
        continue;
      }
      final d = DateTime(
        note.createdAt.year,
        note.createdAt.month,
        note.createdAt.day,
      );
      if (d == today) {
        groups['Today']!.add(note);
      } else if (d == yesterday) {
        groups['Yesterday']!.add(note);
      } else if (d.isAfter(sevenDaysAgo)) {
        groups['Previous 7 Days']!.add(note);
      } else if (d.isAfter(thirtyDaysAgo)) {
        groups['Previous 30 Days']!.add(note);
      } else {
        groups['Older']!.add(note);
      }
    }
    groups.removeWhere((_, v) => v.isEmpty);
    return groups;
  }

  String _formatNoteDate(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final d = DateTime(dt.year, dt.month, dt.day);
    if (d == today) {
      final h = dt.hour;
      final m = dt.minute.toString().padLeft(2, '0');
      final period = h >= 12 ? 'PM' : 'AM';
      final hour = h == 0 ? 12 : (h > 12 ? h - 12 : h);
      return '$hour:$m $period';
    } else if (d == yesterday) {
      return 'Yesterday';
    } else {
      const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      return days[dt.weekday - 1];
    }
  }

  // ── Responsive folder top bar — always visible ───────────────────────────
  Widget _buildFolderBar(
    BuildContext context,
    List<Folder> folders,
    bool isDark,
  ) {
    const accentColor = Color(0xFFFF9F0A);
    final allNotesCount = widget.appState.notes.length;

    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        children: [
          // ── "All Notes" chip — always first ─────────────────────────────
          _FolderChip(
            label: 'All Notes',
            icon: Icons.note_alt,
            count: allNotesCount,
            color: accentColor,
            selected: _filterFolderId == null,
            isDark: isDark,
            onTap: () => setState(() => _filterFolderId = null),
            onLongPress: null,
          ),

          // ── One chip per folder ──────────────────────────────────────────
          ...folders.map((folder) {
            final count = widget.appState.notesInFolder(folder.id).length;
            return _FolderChip(
              label: folder.name,
              icon: Icons.folder,
              count: count,
              color: folder.color,
              selected: _filterFolderId == folder.id,
              isDark: isDark,
              onTap: () => setState(
                () => _filterFolderId =
                    _filterFolderId == folder.id ? null : folder.id,
              ),
              onLongPress: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => FolderDetailPage(
                    folder: folder,
                    appState: widget.appState,
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.appState,
      builder: (context, _) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final bgColor =
            isDark ? const Color(0xFF1C1C1E) : const Color(0xFFF2F2F7);
        final cardColor = isDark ? const Color(0xFF2C2C2E) : Colors.white;
        final sectionColor =
            isDark ? const Color(0xFF1C1C1E) : const Color(0xFFF2F2F7);
        const accentColor = Color(0xFFFF9F0A);

        final folders = widget.appState.folders;

        // Apply search + tag + folder filter
        final allNotes = widget.appState.notes;
        final filtered = allNotes.where((n) {
          final matchSearch = search.isEmpty ||
              n.title.toLowerCase().contains(search.toLowerCase()) ||
              n.content.toLowerCase().contains(search.toLowerCase());
          final matchTag = filterTag == null || n.tags.contains(filterTag);
          final matchFolder =
              _filterFolderId == null || n.folderId == _filterFolderId;
          return matchSearch && matchTag && matchFolder;
        }).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

        final groups = _groupNotes(filtered);
        final allTags = widget.appState.allTags;

        final List<_ListItem> items = [];
        for (final entry in groups.entries) {
          items.add(_SectionHeader(entry.key));
          for (final note in entry.value) {
            items.add(_NoteItem(note));
          }
        }

        // Determine displayed folder name for the large title
        String titleText = 'Notes';
        if (_filterFolderId != null) {
          try {
            titleText = folders.firstWhere((f) => f.id == _filterFolderId).name;
          } catch (_) {
            titleText = 'Notes';
          }
        }

        return Scaffold(
          backgroundColor: bgColor,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                // ── Responsive Folder Top Bar — always visible ────────────
                _buildFolderBar(context, folders, isDark),
                Divider(
                  height: 1,
                  thickness: 0.5,
                  // ignore: deprecated_member_use
                  color: Colors.grey.withOpacity(0.2),
                ),

                // ── Large title ───────────────────────────────────────────
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: _showLargeTitle ? 56 : 0,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            titleText,
                            style: TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : Colors.black,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ),
                        // More menu (shown beside title when folder bar is visible)
                        if (folders.isNotEmpty)
                          GestureDetector(
                            onTap: () => setState(
                                () => _speedDialOpen = !_speedDialOpen),
                            child: Container(
                              width: 32,
                              height: 32,
                              decoration: const BoxDecoration(
                                color: accentColor,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.more_horiz,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                // ── Search bar ────────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                  child: CupertinoSearchBar(
                    isDark: isDark,
                    onChanged: (v) => setState(() => search = v),
                  ),
                ),

                // ── Tag filter chips ──────────────────────────────────────
                if (allTags.isNotEmpty)
                  SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        _TagChip(
                          label: 'All',
                          selected: filterTag == null,
                          accentColor: accentColor,
                          onTap: () => setState(() => filterTag = null),
                        ),
                        ...allTags.map(
                          (tag) => _TagChip(
                            label: '#$tag',
                            selected: filterTag == tag,
                            accentColor: accentColor,
                            onTap: () => setState(
                              () => filterTag = filterTag == tag ? null : tag,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                // ── Notes list ────────────────────────────────────────────
                Expanded(
                  child: items.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.note_alt_outlined,
                                size: 64,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                search.isNotEmpty
                                    ? 'No results for "$search"'
                                    : _filterFolderId != null
                                        ? 'No notes in this folder'
                                        : 'No Notes',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? Colors.grey.shade400
                                      : Colors.grey.shade600,
                                ),
                              ),
                              if (search.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    'Tap the compose button to write a note.',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey.shade500,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.only(bottom: 100),
                          itemCount: items.length,
                          itemBuilder: (ctx, i) {
                            final item = items[i];
                            if (item is _SectionHeader) {
                              return Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(20, 20, 20, 6),
                                child: Text(
                                  item.title,
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w600,
                                    color: isDark ? Colors.white : Colors.black,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              );
                            }
                            final noteItem = item as _NoteItem;
                            final note = noteItem.note;
                            final isLast = i == items.length - 1 ||
                                items[i + 1] is _SectionHeader;
                            final isFirst =
                                i == 0 || items[i - 1] is _SectionHeader;

                            return Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                              child: _AppleNoteRow(
                                note: note,
                                isFirst: isFirst,
                                isLast: isLast,
                                cardColor: cardColor,
                                sectionColor: sectionColor,
                                accentColor: accentColor,
                                dateLabel: _formatNoteDate(note.createdAt),
                                onTap: () async {
                                  if (note.isLocked) {
                                    final ok = await _verifyPin(ctx);
                                    if (!ok) return;
                                  }
                                  openNoteEditor(note: note);
                                },
                                onPin: () =>
                                    widget.appState.togglePinNote(note.id),
                                onLock: () =>
                                    widget.appState.toggleLockNote(note.id),
                                onDelete: () =>
                                    widget.appState.deleteNote(note.id),
                                onCopy: () {
                                  Clipboard.setData(ClipboardData(
                                    text: "${note.title}\n\n${note.content}",
                                  ));
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    const SnackBar(
                                      content: Text("Copied to clipboard!"),
                                    ),
                                  );
                                },
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),

          // ── Speed dial / compose FAB ──────────────────────────────────────
          floatingActionButton: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (_speedDialOpen) ...[
                _AppleSpeedDialItem(
                  icon: Icons.note_add,
                  label: "New Note",
                  accentColor: accentColor,
                  onTap: () {
                    setState(() => _speedDialOpen = false);
                    openNoteEditor();
                  },
                ),
                const SizedBox(height: 8),
                _AppleSpeedDialItem(
                  icon: Icons.bolt,
                  label: "Quick Capture",
                  accentColor: Colors.orange,
                  onTap: () {
                    setState(() => _speedDialOpen = false);
                    _quickCapture(context);
                  },
                ),
                const SizedBox(height: 8),
              ],
              FloatingActionButton(
                backgroundColor: accentColor,
                foregroundColor: Colors.white,
                elevation: 4,
                onPressed: () {
                  if (_speedDialOpen) {
                    setState(() => _speedDialOpen = false);
                  } else {
                    openNoteEditor();
                  }
                },
                child: const Icon(Icons.edit_outlined, size: 24),
              ),
            ],
          ),
        );
      },
    );
  }

  void _quickCapture(BuildContext context) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.bolt, color: Colors.orange),
            SizedBox(width: 8),
            Text("Quick Capture"),
          ],
        ),
        content: TextField(
          controller: ctrl,
          maxLines: 4,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: "Jot down your thought...",
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.save, size: 16),
            label: const Text("Save"),
            onPressed: () {
              if (ctrl.text.trim().isEmpty) return;
              widget.appState.addNote(
                Note(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  title:
                      "Quick Note ${DateTime.now().hour}:${DateTime.now().minute.toString().padLeft(2, '0')}",
                  content: ctrl.text.trim(),
                  createdAt: DateTime.now(),
                  color: const Color(0xFFFFF9C4),
                  tags: ['quick'],
                ),
              );
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text("⚡ Quick note saved!"),
                  duration: Duration(seconds: 2),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ── Folder chip widget ────────────────────────────────────────────────────────
class _FolderChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final int count;
  final Color color;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const _FolderChip({
    required this.label,
    required this.icon,
    required this.count,
    required this.color,
    required this.selected,
    required this.isDark,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? color
        : (isDark ? const Color(0xFF3A3A3C) : const Color(0xFFE5E5EA));
    final labelColor = selected
        ? Colors.white
        : (isDark ? Colors.grey.shade200 : Colors.grey.shade800);

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 13, color: labelColor),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: labelColor,
                  ),
                ),
                if (count > 0) ...[
                  const SizedBox(width: 5),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: selected
                          // ignore: deprecated_member_use
                          ? Colors.white.withOpacity(0.35)
                          // ignore: deprecated_member_use
                          : color.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '$count',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: selected ? Colors.white : color,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── List item types ───────────────────────────────────────────────────────────
abstract class _ListItem {}

class _SectionHeader extends _ListItem {
  final String title;
  _SectionHeader(this.title);
}

class _NoteItem extends _ListItem {
  final Note note;
  _NoteItem(this.note);
}

// ── Cupertino-style search bar ────────────────────────────────────────────────
class CupertinoSearchBar extends StatefulWidget {
  final bool isDark;
  final ValueChanged<String> onChanged;
  const CupertinoSearchBar({
    super.key,
    required this.isDark,
    required this.onChanged,
  });

  @override
  State<CupertinoSearchBar> createState() => _CupertinoSearchBarState();
}

class _CupertinoSearchBarState extends State<CupertinoSearchBar> {
  final _ctrl = TextEditingController();
  bool _hasText = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      decoration: BoxDecoration(
        color:
            widget.isDark ? const Color(0xFF3A3A3C) : const Color(0xFFE5E5EA),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const SizedBox(width: 8),
          Icon(Icons.search, color: Colors.grey.shade500, size: 18),
          const SizedBox(width: 6),
          Expanded(
            child: TextField(
              controller: _ctrl,
              onChanged: (v) {
                setState(() => _hasText = v.isNotEmpty);
                widget.onChanged(v);
              },
              style: TextStyle(
                fontSize: 15,
                color: widget.isDark ? Colors.white : Colors.black,
              ),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: 'Search',
                hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 15),
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (_hasText)
            GestureDetector(
              onTap: () {
                _ctrl.clear();
                setState(() => _hasText = false);
                widget.onChanged('');
              },
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child:
                    Icon(Icons.cancel, color: Colors.grey.shade500, size: 18),
              ),
            )
          else
            const SizedBox(width: 8),
        ],
      ),
    );
  }
}

// ── Tag chip ──────────────────────────────────────────────────────────────────
class _TagChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color accentColor;
  final VoidCallback onTap;

  const _TagChip({
    required this.label,
    required this.selected,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          // ignore: deprecated_member_use
          color: selected ? accentColor : Colors.grey.withOpacity(0.15),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: selected ? Colors.white : Colors.grey.shade600,
            fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

// ── Apple-style note row ──────────────────────────────────────────────────────
class _AppleNoteRow extends StatelessWidget {
  final Note note;
  final bool isFirst;
  final bool isLast;
  final Color cardColor;
  final Color sectionColor;
  final Color accentColor;
  final String dateLabel;
  final VoidCallback onTap;
  final VoidCallback onPin;
  final VoidCallback onLock;
  final VoidCallback onDelete;
  final VoidCallback onCopy;

  const _AppleNoteRow({
    required this.note,
    required this.isFirst,
    required this.isLast,
    required this.cardColor,
    required this.sectionColor,
    required this.accentColor,
    required this.dateLabel,
    required this.onTap,
    required this.onPin,
    required this.onLock,
    required this.onDelete,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.vertical(
        top: isFirst ? const Radius.circular(12) : Radius.zero,
        bottom: isLast ? const Radius.circular(12) : Radius.zero,
      ),
      child: Container(
        color: cardColor,
        child: Column(
          children: [
            InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              if (note.isPinned)
                                Padding(
                                  padding: const EdgeInsets.only(right: 4),
                                  child: Icon(Icons.push_pin,
                                      size: 12, color: accentColor),
                                ),
                              if (note.isLocked)
                                const Padding(
                                  padding: EdgeInsets.only(right: 4),
                                  child: Icon(Icons.lock,
                                      size: 12, color: Colors.orange),
                                ),
                              Expanded(
                                child: Text(
                                  note.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Text(
                                dateLabel,
                                style: TextStyle(
                                    fontSize: 13, color: Colors.grey.shade500),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  note.isLocked
                                      ? '🔒 Locked'
                                      : note.content.isEmpty
                                          ? 'No additional text'
                                          : note.content.replaceAll('\n', ' '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey.shade500),
                                ),
                              ),
                            ],
                          ),
                          if (note.tags.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 4,
                              children: note.tags
                                  .take(2)
                                  .map((t) => Text('#$t',
                                      style: TextStyle(
                                          fontSize: 11, color: accentColor)))
                                  .toList(),
                            ),
                          ],
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      iconSize: 20,
                      iconColor: Colors.grey.shade400,
                      onSelected: (v) {
                        if (v == 'pin') onPin();
                        if (v == 'lock') onLock();
                        if (v == 'copy') onCopy();
                        if (v == 'delete') onDelete();
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'pin',
                          child: Row(children: [
                            Icon(
                              note.isPinned
                                  ? Icons.push_pin_outlined
                                  : Icons.push_pin,
                              size: 16,
                              color: accentColor,
                            ),
                            const SizedBox(width: 8),
                            Text(note.isPinned ? 'Unpin' : 'Pin'),
                          ]),
                        ),
                        PopupMenuItem(
                          value: 'lock',
                          child: Row(children: [
                            Icon(
                              note.isLocked ? Icons.lock_open : Icons.lock,
                              size: 16,
                              color: Colors.orange,
                            ),
                            const SizedBox(width: 8),
                            Text(note.isLocked ? 'Unlock' : 'Lock'),
                          ]),
                        ),
                        const PopupMenuItem(
                          value: 'copy',
                          child: Row(children: [
                            Icon(Icons.copy, size: 16),
                            SizedBox(width: 8),
                            Text('Copy'),
                          ]),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Row(children: [
                            Icon(Icons.delete, size: 16, color: Colors.red),
                            SizedBox(width: 8),
                            Text('Delete', style: TextStyle(color: Colors.red)),
                          ]),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (!isLast)
              Padding(
                padding: const EdgeInsets.only(left: 16),
                child: Divider(
                  height: 1,
                  thickness: 0.5,
                  // ignore: deprecated_member_use
                  color: Colors.grey.withOpacity(0.25),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Speed dial item ───────────────────────────────────────────────────────────
class _AppleSpeedDialItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color accentColor;
  final VoidCallback onTap;

  const _AppleSpeedDialItem({
    required this.icon,
    required this.label,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Card(
          elevation: 4,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Text(label, style: const TextStyle(fontSize: 13)),
          ),
        ),
        const SizedBox(width: 8),
        FloatingActionButton.small(
          heroTag: label,
          backgroundColor: accentColor,
          foregroundColor: Colors.white,
          onPressed: onTap,
          child: Icon(icon),
        ),
      ],
    );
  }
}
