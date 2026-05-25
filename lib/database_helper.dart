import 'dart:async';
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'note_model.dart';
import 'task_model.dart';
import 'folder_model.dart';
import 'habit_model.dart';
import 'alarm_model.dart';
import 'user_model.dart';

////////////////////////////////////////////////
/// DATABASE HELPER  (SQLite)
/// Replaces SharedPreferences for all models.
/// Version history:
///   1 → initial schema
////////////////////////////////////////////////

class DatabaseHelper {
  static const _dbName = 'memo_app.db';
  static const _dbVersion = 1;

  // ─── Singleton ───────────────────────────────
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();
  static Database? _db;

  Future<Database> get database async {
    _db ??= await _initDb();
    return _db!;
  }

  // ─── Init ────────────────────────────────────
  Future<Database> _initDb() async {
    final path = join(await getDatabasesPath(), _dbName);
    return openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Notes
    await db.execute('''
      CREATE TABLE notes (
        id        TEXT PRIMARY KEY,
        title     TEXT NOT NULL,
        content   TEXT NOT NULL DEFAULT '',
        folderId  TEXT NOT NULL DEFAULT '',
        color     INTEGER NOT NULL DEFAULT 4294967295,
        createdAt TEXT NOT NULL,
        isPinned  INTEGER NOT NULL DEFAULT 0,
        isLocked  INTEGER NOT NULL DEFAULT 0,
        tags      TEXT NOT NULL DEFAULT '[]',
        reminder  TEXT
      )
    ''');

    // Tasks
    await db.execute('''
      CREATE TABLE tasks (
        id       TEXT PRIMARY KEY,
        title    TEXT NOT NULL,
        done     INTEGER NOT NULL DEFAULT 0,
        priority TEXT NOT NULL DEFAULT 'medium',
        dueDate  TEXT
      )
    ''');

    // Folders
    await db.execute('''
      CREATE TABLE folders (
        id    TEXT PRIMARY KEY,
        name  TEXT NOT NULL,
        color INTEGER NOT NULL DEFAULT 4278229503
      )
    ''');

    // Habits
    await db.execute('''
      CREATE TABLE habits (
        id             TEXT PRIMARY KEY,
        name           TEXT NOT NULL,
        emoji          TEXT NOT NULL DEFAULT 'star',
        color          INTEGER NOT NULL DEFAULT 4278222976,
        completedDates TEXT NOT NULL DEFAULT '[]'
      )
    ''');

    // Alarms
    await db.execute('''
      CREATE TABLE alarms (
        id       TEXT PRIMARY KEY,
        label    TEXT NOT NULL DEFAULT 'Alarm',
        hour     INTEGER NOT NULL DEFAULT 8,
        minute   INTEGER NOT NULL DEFAULT 0,
        days     TEXT NOT NULL DEFAULT '[false,false,false,false,false,false,false]',
        isActive INTEGER NOT NULL DEFAULT 1,
        sound    TEXT NOT NULL DEFAULT 'alarm_classic'
      )
    ''');

    // User accounts
    await db.execute('''
      CREATE TABLE accounts (
        id           TEXT PRIMARY KEY,
        name         TEXT NOT NULL,
        email        TEXT NOT NULL UNIQUE,
        passwordHash TEXT NOT NULL
      )
    ''');

    // App settings (key-value)
    await db.execute('''
      CREATE TABLE settings (
        key   TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Future migrations go here
  }

  // ─── SETTINGS ────────────────────────────────
  Future<String?> getSetting(String key) async {
    final db = await database;
    final rows = await db.query('settings',
        where: 'key = ?', whereArgs: [key], limit: 1);
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> setSetting(String key, String value) async {
    final db = await database;
    await db.insert(
      'settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ─── NOTES ───────────────────────────────────
  Future<List<Note>> getNotes() async {
    final db = await database;
    final rows =
        await db.query('notes', orderBy: 'isPinned DESC, createdAt DESC');
    return rows.map(_noteFromRow).toList();
  }

  Future<void> insertNote(Note note) async {
    final db = await database;
    await db.insert('notes', _noteToRow(note),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateNote(Note note) async {
    final db = await database;
    await db.update('notes', _noteToRow(note),
        where: 'id = ?', whereArgs: [note.id]);
  }

  Future<void> deleteNote(String id) async {
    final db = await database;
    await db.delete('notes', where: 'id = ?', whereArgs: [id]);
  }

  Map<String, dynamic> _noteToRow(Note n) => {
        'id': n.id,
        'title': n.title,
        'content': n.content,
        'folderId': n.folderId,
        // ignore: deprecated_member_use
        'color': n.color.value,
        'createdAt': n.createdAt.toIso8601String(),
        'isPinned': n.isPinned ? 1 : 0,
        'isLocked': n.isLocked ? 1 : 0,
        'tags': n.tags.join(','),
        'reminder': n.reminder?.toIso8601String(),
      };

  Note _noteFromRow(Map<String, dynamic> r) => Note(
        id: r['id'] as String,
        title: r['title'] as String,
        content: r['content'] as String? ?? '',
        folderId: r['folderId'] as String? ?? '',
        color: Color(r['color'] as int),
        createdAt: DateTime.parse(r['createdAt'] as String),
        isPinned: (r['isPinned'] as int) == 1,
        isLocked: (r['isLocked'] as int) == 1,
        tags: (r['tags'] as String?)?.isNotEmpty == true
            ? (r['tags'] as String).split(',')
            : [],
        reminder: r['reminder'] != null
            ? DateTime.tryParse(r['reminder'] as String)
            : null,
      );

  // ─── TASKS ───────────────────────────────────
  Future<List<Task>> getTasks() async {
    final db = await database;
    final rows = await db.query('tasks', orderBy: 'rowid ASC');
    return rows.map(_taskFromRow).toList();
  }

  Future<void> insertTask(Task task) async {
    final db = await database;
    await db.insert('tasks', _taskToRow(task),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateTask(Task task) async {
    final db = await database;
    await db.update('tasks', _taskToRow(task),
        where: 'id = ?', whereArgs: [task.id]);
  }

  Future<void> deleteTask(String id) async {
    final db = await database;
    await db.delete('tasks', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteCompletedTasks() async {
    final db = await database;
    await db.delete('tasks', where: 'done = ?', whereArgs: [1]);
  }

  Map<String, dynamic> _taskToRow(Task t) => {
        'id': t.id,
        'title': t.title,
        'done': t.done ? 1 : 0,
        'priority': t.priority,
        'dueDate': t.dueDate?.toIso8601String(),
      };

  Task _taskFromRow(Map<String, dynamic> r) => Task(
        id: r['id'] as String,
        title: r['title'] as String,
        done: (r['done'] as int) == 1,
        priority: r['priority'] as String? ?? 'medium',
        dueDate: r['dueDate'] != null
            ? DateTime.tryParse(r['dueDate'] as String)
            : null,
      );

  // ─── FOLDERS ─────────────────────────────────
  Future<List<Folder>> getFolders() async {
    final db = await database;
    final rows = await db.query('folders', orderBy: 'rowid ASC');
    return rows.map(_folderFromRow).toList();
  }

  Future<void> insertFolder(Folder folder) async {
    final db = await database;
    await db.insert('folders', _folderToRow(folder),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteFolder(String id) async {
    final db = await database;
    await db.delete('folders', where: 'id = ?', whereArgs: [id]);
    // Unlink notes from deleted folder
    await db.update('notes', {'folderId': ''},
        where: 'folderId = ?', whereArgs: [id]);
  }

  Map<String, dynamic> _folderToRow(Folder f) => {
        'id': f.id,
        'name': f.name,
        // ignore: deprecated_member_use
        'color': f.color.value,
      };

  Folder _folderFromRow(Map<String, dynamic> r) => Folder(
        id: r['id'] as String,
        name: r['name'] as String,
        color: Color(r['color'] as int),
      );

  // ─── HABITS ──────────────────────────────────
  Future<List<Habit>> getHabits() async {
    final db = await database;
    final rows = await db.query('habits', orderBy: 'rowid ASC');
    return rows.map(_habitFromRow).toList();
  }

  Future<void> insertHabit(Habit habit) async {
    final db = await database;
    await db.insert('habits', _habitToRow(habit),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateHabit(Habit habit) async {
    final db = await database;
    await db.update('habits', _habitToRow(habit),
        where: 'id = ?', whereArgs: [habit.id]);
  }

  Future<void> deleteHabit(String id) async {
    final db = await database;
    await db.delete('habits', where: 'id = ?', whereArgs: [id]);
  }

  Map<String, dynamic> _habitToRow(Habit h) => {
        'id': h.id,
        'name': h.name,
        'emoji': h.emoji,
        // ignore: deprecated_member_use
        'color': h.color.value,
        'completedDates':
            h.completedDates.map((d) => d.toIso8601String()).join(','),
      };

  Habit _habitFromRow(Map<String, dynamic> r) => Habit(
        id: r['id'] as String,
        name: r['name'] as String,
        emoji: r['emoji'] as String? ?? 'star',
        color: Color(r['color'] as int),
        completedDates: (r['completedDates'] as String?)?.isNotEmpty == true
            ? (r['completedDates'] as String)
                .split(',')
                .map((s) => DateTime.tryParse(s))
                .whereType<DateTime>()
                .toList()
            : [],
      );

  // ─── ALARMS ──────────────────────────────────
  Future<List<Alarm>> getAlarms() async {
    final db = await database;
    final rows = await db.query('alarms', orderBy: 'rowid ASC');
    return rows.map(_alarmFromRow).toList();
  }

  Future<void> insertAlarm(Alarm alarm) async {
    final db = await database;
    await db.insert('alarms', _alarmToRow(alarm),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateAlarm(Alarm alarm) async {
    final db = await database;
    await db.update('alarms', _alarmToRow(alarm),
        where: 'id = ?', whereArgs: [alarm.id]);
  }

  Future<void> deleteAlarm(String id) async {
    final db = await database;
    await db.delete('alarms', where: 'id = ?', whereArgs: [id]);
  }

  Map<String, dynamic> _alarmToRow(Alarm a) => {
        'id': a.id,
        'label': a.label,
        'hour': a.time.hour,
        'minute': a.time.minute,
        'days': a.days.map((d) => d ? '1' : '0').join(','),
        'isActive': a.isActive ? 1 : 0,
        'sound': a.sound,
      };

  Alarm _alarmFromRow(Map<String, dynamic> r) => Alarm(
        id: r['id'] as String,
        label: r['label'] as String? ?? 'Alarm',
        time: TimeOfDay(
          hour: r['hour'] as int,
          minute: r['minute'] as int,
        ),
        days: (r['days'] as String?)?.isNotEmpty == true
            ? (r['days'] as String).split(',').map((s) => s == '1').toList()
            : List.filled(7, false),
        isActive: (r['isActive'] as int) == 1,
        sound: r['sound'] as String? ?? 'alarm_classic',
      );

  // ─── ACCOUNTS ────────────────────────────────
  Future<List<UserAccount>> getAccounts() async {
    final db = await database;
    final rows = await db.query('accounts');
    return rows.map(_accountFromRow).toList();
  }

  Future<void> insertAccount(UserAccount account) async {
    final db = await database;
    await db.insert('accounts', _accountToRow(account),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<bool> emailExists(String email) async {
    final db = await database;
    final rows = await db.query('accounts',
        where: 'LOWER(email) = ?', whereArgs: [email.toLowerCase()], limit: 1);
    return rows.isNotEmpty;
  }

  Future<UserAccount?> findByEmail(String email) async {
    final db = await database;
    final rows = await db.query('accounts',
        where: 'LOWER(email) = ?', whereArgs: [email.toLowerCase()], limit: 1);
    if (rows.isEmpty) return null;
    return _accountFromRow(rows.first);
  }

  Map<String, dynamic> _accountToRow(UserAccount a) => {
        'id': a.id,
        'name': a.name,
        'email': a.email,
        'passwordHash': a.passwordHash,
      };

  UserAccount _accountFromRow(Map<String, dynamic> r) => UserAccount(
        id: r['id'] as String,
        name: r['name'] as String,
        email: r['email'] as String,
        passwordHash: r['passwordHash'] as String,
      );

  // ─── Utility ─────────────────────────────────
  /// Drops and recreates all tables (for debug/reset only).
  Future<void> resetDatabase() async {
    final db = await database;
    for (final t in [
      'notes',
      'tasks',
      'folders',
      'habits',
      'alarms',
      'accounts',
      'settings'
    ]) {
      await db.delete(t);
    }
  }
}
