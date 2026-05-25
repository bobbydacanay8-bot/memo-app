import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'note_model.dart';
import 'task_model.dart';
import 'folder_model.dart';
import 'habit_model.dart';
import 'alarm_model.dart';
import 'user_model.dart';

export 'note_model.dart';
export 'task_model.dart';
export 'folder_model.dart';
export 'habit_model.dart';
export 'alarm_model.dart';
export 'user_model.dart';

class AppState extends ChangeNotifier {
  bool darkMode = false;
  List<Note> notes = [];
  List<Task> tasks = [];
  List<Folder> folders = [];
  List<Habit> habits = [];
  List<Alarm> alarms = [];
  String _notePin = '1234';
  String get notePin => _notePin;
  set notePin(String pin) {
    _notePin = pin;
    sharedPrefs.setString('notePin', pin);
  }

  List<UserAccount> _accounts = [];
  UserAccount? currentUser;
  bool get isLoggedIn => currentUser != null;

  late SharedPreferences sharedPrefs;

  AppState() {
    _init();
  }

  Future<void> _init() async {
    sharedPrefs = await SharedPreferences.getInstance();
    _load();
  }

  void _load() {
    final notesJson = sharedPrefs.getString('notes');
    if (notesJson != null) {
      notes =
          (jsonDecode(notesJson) as List).map((e) => Note.fromJson(e)).toList();
    }
    final accountsJson = sharedPrefs.getString('accounts');
    if (accountsJson != null) {
      _accounts = (jsonDecode(accountsJson) as List)
          .map((e) => UserAccount.fromJson(e))
          .toList();
    }
    final savedUserId = sharedPrefs.getString('loggedInUserId');
    if (savedUserId != null) {
      try {
        currentUser = _accounts.firstWhere((a) => a.id == savedUserId);
      } catch (_) {}
    }
    final tasksJson = sharedPrefs.getString('tasks');
    if (tasksJson != null) {
      tasks =
          (jsonDecode(tasksJson) as List).map((e) => Task.fromJson(e)).toList();
    }
    final foldersJson = sharedPrefs.getString('folders');
    if (foldersJson != null) {
      folders = (jsonDecode(foldersJson) as List)
          .map((e) => Folder.fromJson(e))
          .toList();
    }
    final habitsJson = sharedPrefs.getString('habits');
    if (habitsJson != null) {
      habits = (jsonDecode(habitsJson) as List)
          .map((e) => Habit.fromJson(e))
          .toList();
    }
    final alarmsJson = sharedPrefs.getString('alarms');
    if (alarmsJson != null) {
      alarms = (jsonDecode(alarmsJson) as List)
          .map((e) => Alarm.fromJson(e))
          .toList();
    }
    darkMode = sharedPrefs.getBool('darkMode') ?? false;
    _notePin = sharedPrefs.getString('notePin') ?? '1234';
    notifyListeners();
  }

  void _saveNotes() => sharedPrefs.setString(
      'notes', jsonEncode(notes.map((n) => n.toJson()).toList()));
  void _saveTasks() => sharedPrefs.setString(
      'tasks', jsonEncode(tasks.map((t) => t.toJson()).toList()));
  void _saveFolders() => sharedPrefs.setString(
      'folders', jsonEncode(folders.map((f) => f.toJson()).toList()));
  void _saveHabits() => sharedPrefs.setString(
      'habits', jsonEncode(habits.map((h) => h.toJson()).toList()));
  void _saveAlarms() => sharedPrefs.setString(
      'alarms', jsonEncode(alarms.map((a) => a.toJson()).toList()));
  void _saveAccounts() => sharedPrefs.setString(
      'accounts', jsonEncode(_accounts.map((a) => a.toJson()).toList()));

  // ── Notes ────────────────────────────────────────────────────────
  void addNote(Note note) {
    notes.insert(0, note);
    _saveNotes();
    notifyListeners();
  }

  void updateNote(Note note) {
    final i = notes.indexWhere((n) => n.id == note.id);
    if (i != -1) notes[i] = note;
    _saveNotes();
    notifyListeners();
  }

  void deleteNote(String id) {
    notes.removeWhere((n) => n.id == id);
    _saveNotes();
    notifyListeners();
  }

  void togglePinNote(String id) {
    final i = notes.indexWhere((n) => n.id == id);
    if (i != -1) {
      notes[i].isPinned = !notes[i].isPinned;
      _saveNotes();
      notifyListeners();
    }
  }

  void toggleLockNote(String id) {
    final i = notes.indexWhere((n) => n.id == id);
    if (i != -1) {
      notes[i].isLocked = !notes[i].isLocked;
      _saveNotes();
      notifyListeners();
    }
  }

  List<String> get allTags {
    final Set<String> tags = {};
    for (final n in notes) {
      tags.addAll(n.tags);
    }
    return tags.toList()..sort();
  }

  // ── Tasks ────────────────────────────────────────────────────────
  void addTask(Task task) {
    tasks.add(task);
    _saveTasks();
    notifyListeners();
  }

  void updateTask(Task task) {
    final i = tasks.indexWhere((t) => t.id == task.id);
    if (i != -1) tasks[i] = task;
    _saveTasks();
    notifyListeners();
  }

  void deleteTask(String id) {
    tasks.removeWhere((t) => t.id == id);
    _saveTasks();
    notifyListeners();
  }

  void toggleTask(String id) {
    final i = tasks.indexWhere((t) => t.id == id);
    if (i != -1) tasks[i].done = !tasks[i].done;
    _saveTasks();
    notifyListeners();
  }

  void deleteCompletedTasks() {
    tasks.removeWhere((t) => t.done);
    _saveTasks();
    notifyListeners();
  }

  // ── Folders ──────────────────────────────────────────────────────
  void addFolder(Folder folder) {
    folders.add(folder);
    _saveFolders();
    notifyListeners();
  }

  void deleteFolder(String id) {
    folders.removeWhere((f) => f.id == id);
    for (var n in notes) {
      if (n.folderId == id) n.folderId = '';
    }
    _saveFolders();
    _saveNotes();
    notifyListeners();
  }

  List<Note> notesInFolder(String folderId) =>
      notes.where((n) => n.folderId == folderId).toList();

  // ── Habits ───────────────────────────────────────────────────────
  void addHabit(Habit habit) {
    habits.add(habit);
    _saveHabits();
    notifyListeners();
  }

  void deleteHabit(String id) {
    habits.removeWhere((h) => h.id == id);
    _saveHabits();
    notifyListeners();
  }

  void toggleHabitToday(String id) {
    final i = habits.indexWhere((h) => h.id == id);
    if (i == -1) return;
    final habit = habits[i];
    final today = DateTime.now();
    if (habit.isCompletedToday()) {
      habits[i].completedDates = habit.completedDates
          .where((d) => !(d.year == today.year &&
              d.month == today.month &&
              d.day == today.day))
          .toList();
    } else {
      habits[i].completedDates = [...habit.completedDates, today];
    }
    _saveHabits();
    notifyListeners();
  }

  // ── Alarms ───────────────────────────────────────────────────────
  void addAlarm(Alarm alarm) {
    alarms.add(alarm);
    _saveAlarms();
    notifyListeners();
  }

  void deleteAlarm(String id) {
    alarms.removeWhere((a) => a.id == id);
    _saveAlarms();
    notifyListeners();
  }

  void toggleAlarm(String id) {
    final i = alarms.indexWhere((a) => a.id == id);
    if (i != -1) alarms[i].isActive = !alarms[i].isActive;
    _saveAlarms();
    notifyListeners();
  }

  // ── Auth ─────────────────────────────────────────────────────────
  String? signUp(String name, String email, String password) {
    final trimEmail = email.trim().toLowerCase();
    if (name.trim().isEmpty) return 'Name cannot be empty.';
    if (!trimEmail.contains('@') || !trimEmail.contains('.')) {
      return 'Please enter a valid email.';
    }
    if (password.length < 6) return 'Password must be at least 6 characters.';
    if (_accounts.any((a) => a.email.toLowerCase() == trimEmail)) {
      return 'An account with this email already exists.';
    }
    final account = UserAccount(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name.trim(),
      email: trimEmail,
      passwordHash: UserAccount.hashPassword(password),
    );
    _accounts.add(account);
    _saveAccounts();
    currentUser = account;
    sharedPrefs.setString('loggedInUserId', account.id);
    notifyListeners();
    return null;
  }

  String? login(String email, String password) {
    final trimEmail = email.trim().toLowerCase();
    try {
      final found =
          _accounts.firstWhere((a) => a.email.toLowerCase() == trimEmail);
      if (found.passwordHash != UserAccount.hashPassword(password)) {
        return 'Incorrect password.';
      }
      currentUser = found;
      sharedPrefs.setString('loggedInUserId', found.id);
      notifyListeners();
      return null;
    } catch (_) {
      return 'No account found with that email.';
    }
  }

  void logout() {
    currentUser = null;
    sharedPrefs.remove('loggedInUserId');
    notifyListeners();
  }

  void toggleDarkMode(bool value) {
    darkMode = value;
    sharedPrefs.setBool('darkMode', value);
    notifyListeners();
  }
}
