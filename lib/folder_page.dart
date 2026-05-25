import 'package:flutter/material.dart';
import '../app_state.dart';

/// FOLDER PAGE
////////////////////////////////////////////////

class FolderPage extends StatefulWidget {
  final AppState appState;
  const FolderPage({super.key, required this.appState});

  @override
  State<FolderPage> createState() => _FolderPageState();
}

class _FolderPageState extends State<FolderPage> {
  static const List<Color> folderColors = [
    Colors.deepPurple,
    Colors.blue,
    Colors.teal,
    Colors.orange,
    Colors.pink,
    Colors.indigo,
  ];

  void addFolder() {
    final ctrl = TextEditingController();
    Color selectedColor = Colors.deepPurple;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text("New Folder"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: ctrl,
                decoration: const InputDecoration(
                  hintText: "Folder name",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: folderColors
                    .map(
                      (c) => GestureDetector(
                        onTap: () => setDialog(() => selectedColor = c),
                        child: Container(
                          margin: const EdgeInsets.only(right: 8),
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: selectedColor == c
                                  ? Colors.black
                                  : Colors.transparent,
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () {
                if (ctrl.text.trim().isEmpty) return;
                widget.appState.addFolder(
                  Folder(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    name: ctrl.text.trim(),
                    color: selectedColor,
                  ),
                );
                Navigator.pop(ctx);
              },
              child: const Text("Create"),
            ),
          ],
        ),
      ),
    );
  }

  void openFolder(Folder folder) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            FolderDetailPage(folder: folder, appState: widget.appState),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.appState,
      builder: (context, _) {
        final folders = widget.appState.folders;
        return Scaffold(
          appBar: AppBar(
            title: const Text(
              "Folders",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          body: folders.isEmpty
              ? const Center(
                  child: Text(
                    "No folders yet. Tap + to create one!",
                    style: TextStyle(color: Colors.grey),
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                    childAspectRatio: 1.2,
                  ),
                  itemCount: folders.length,
                  itemBuilder: (ctx, i) {
                    final folder = folders[i];
                    final count =
                        widget.appState.notesInFolder(folder.id).length;
                    return GestureDetector(
                      onTap: () => openFolder(folder),
                      child: Card(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Stack(
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                gradient: LinearGradient(
                                  colors: [
                                    // ignore: deprecated_member_use
                                    folder.color.withOpacity(0.7),
                                    folder.color,
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.folder,
                                          color: Colors.white, size: 28),
                                      const Spacer(),
                                      PopupMenuButton<String>(
                                        iconColor: Colors.white,
                                        onSelected: (v) {
                                          if (v == 'delete') {
                                            widget.appState
                                                .deleteFolder(folder.id);
                                          }
                                        },
                                        itemBuilder: (_) => [
                                          const PopupMenuItem(
                                            value: 'delete',
                                            child: Text(
                                              'Delete',
                                              style:
                                                  TextStyle(color: Colors.red),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const Spacer(),
                                  Text(
                                    folder.name,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Text(
                                    "$count note${count == 1 ? '' : 's'}",
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: addFolder,
            icon: const Icon(Icons.create_new_folder),
            label: const Text("New Folder"),
          ),
        );
      },
    );
  }
}

class FolderDetailPage extends StatelessWidget {
  final Folder folder;
  final AppState appState;

  const FolderDetailPage({
    super.key,
    required this.folder,
    required this.appState,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appState,
      builder: (context, _) {
        final notes = appState.notesInFolder(folder.id);
        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                Icon(Icons.folder, color: folder.color),
                const SizedBox(width: 8),
                Text(folder.name),
              ],
            ),
          ),
          body: notes.isEmpty
              ? const Center(
                  child: Text(
                    "No notes in this folder.",
                    style: TextStyle(color: Colors.grey),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: notes.length,
                  itemBuilder: (ctx, i) {
                    final note = notes[i];
                    return Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        leading: note.isLocked
                            ? const Icon(Icons.lock, color: Colors.orange)
                            : null,
                        title: Text(
                          note.title,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: note.isLocked
                            ? const Text("Locked")
                            : note.content.isNotEmpty
                                ? Text(
                                    note.content,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  )
                                : null,
                        trailing: Text(
                          "${note.createdAt.day}/${note.createdAt.month}/${note.createdAt.year}",
                          style:
                              const TextStyle(fontSize: 11, color: Colors.grey),
                        ),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}

////////////////////////////////////////////////
