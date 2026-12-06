import 'package:sqflite/sqflite.dart';

import '../../core/app_events.dart';
import '../../core/dates.dart';
import '../../core/utils.dart';
import '../db/app_database.dart';
import '../models/task.dart';

/// تنها نقطهٔ نوشتن روی تسک‌ها.
class TaskRepository {
  Future<Database> get _db => AppDatabase.instance.database;

  /// کارهای امروز: هر چیزی که سررسیدش تا پایان امروز است و انجام نشده،
  /// به‌همراه کارهای عقب‌افتاده.
  Future<List<Task>> today() async {
    final db = await _db;
    final end = DualDate.toMs(DualDate.endOfDay(DateTime.now()));
    final rows = await db.query(
      'tasks',
      where: 'done = 0 AND due_at IS NOT NULL AND due_at <= ?',
      whereArgs: [end],
      orderBy: 'due_at ASC',
    );
    return rows.map(Task.fromMap).toList();
  }

  Future<List<Task>> onDay(DateTime day) async {
    final db = await _db;
    final rows = await db.query(
      'tasks',
      where: 'due_at >= ? AND due_at <= ?',
      whereArgs: [
        DualDate.toMs(DualDate.startOfDay(day)),
        DualDate.toMs(DualDate.endOfDay(day)),
      ],
      orderBy: 'done ASC, due_at ASC',
    );
    return rows.map(Task.fromMap).toList();
  }

  Future<List<Task>> openTasks({int limit = 100}) async {
    final db = await _db;
    final rows = await db.query(
      'tasks',
      where: 'done = 0',
      orderBy: 'due_at IS NULL, due_at ASC',
      limit: limit,
    );
    return rows.map(Task.fromMap).toList();
  }

  Future<List<Task>> byItem(String itemId) async {
    final db = await _db;
    final rows = await db.query(
      'tasks',
      where: 'item_id = ?',
      whereArgs: [itemId],
    );
    return rows.map(Task.fromMap).toList();
  }

  Future<Task?> byId(String id) async {
    final db = await _db;
    final rows = await db.query('tasks', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    return Task.fromMap(rows.first);
  }

  Future<Task> create({
    required String title,
    String? itemId,
    String? blockId,
    DateTime? dueAt,
    DateTime? remindAt,
    int priority = 0,
  }) async {
    final db = await _db;
    final now = DateTime.now();
    final task = Task(
      id: newId(),
      title: title.trim(),
      itemId: itemId,
      blockId: blockId,
      dueAt: dueAt,
      remindAt: remindAt,
      priority: priority,
      createdAt: now,
      updatedAt: now,
    );
    await db.insert('tasks', task.toMap());
    AppEvents.bump();
    return task;
  }

  Future<void> toggle(String id) async {
    final db = await _db;
    final task = await byId(id);
    if (task == null) return;
    final now = DateTime.now();
    final done = !task.done;
    await db.update(
      'tasks',
      {
        'done': done ? 1 : 0,
        'completed_at': done ? DualDate.toMs(now) : null,
        'updated_at': DualDate.toMs(now),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    AppEvents.bump();
  }

  Future<void> rename(String id, String title) async {
    final db = await _db;
    await db.update(
      'tasks',
      {'title': title.trim(), 'updated_at': DualDate.toMs(DateTime.now())},
      where: 'id = ?',
      whereArgs: [id],
    );
    AppEvents.bump();
  }

  Future<void> reschedule(String id, DateTime? dueAt, {DateTime? remindAt}) async {
    final db = await _db;
    await db.update(
      'tasks',
      {
        'due_at': dueAt == null ? null : DualDate.toMs(dueAt),
        'remind_at': remindAt == null ? null : DualDate.toMs(remindAt),
        'updated_at': DualDate.toMs(DateTime.now()),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    AppEvents.bump();
  }

  Future<void> delete(String id) async {
    final db = await _db;
    await db.delete('tasks', where: 'id = ?', whereArgs: [id]);
    AppEvents.bump();
  }

  /// تکمیل تسک‌هایی که عنوانشان با عبارت داده‌شده هم‌خوانی دارد (دستیار).
  Future<List<Task>> findOpenByTitle(String query) async {
    final db = await _db;
    final rows = await db.query(
      'tasks',
      where: 'done = 0 AND title LIKE ?',
      whereArgs: ['%${query.trim()}%'],
      orderBy: 'due_at IS NULL, due_at ASC',
      limit: 20,
    );
    return rows.map(Task.fromMap).toList();
  }

  Future<int> overdueCount() async {
    final db = await _db;
    final now = DualDate.toMs(DateTime.now());
    return Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM tasks WHERE done = 0 AND due_at IS NOT NULL AND due_at < ?',
            [now],
          ),
        ) ??
        0;
  }
}
