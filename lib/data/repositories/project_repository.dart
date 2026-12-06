import 'package:sqflite/sqflite.dart';

import '../../core/app_events.dart';
import '../../core/utils.dart';
import '../db/app_database.dart';
import '../models/project.dart';

class ProjectRepository {
  Future<Database> get _db => AppDatabase.instance.database;

  static const _colors = <int>[
    0xFF5B7FFF,
    0xFF00A884,
    0xFFF2994A,
    0xFFEB5757,
    0xFF9B51E0,
    0xFF2D9CDB,
  ];

  static const _icons = <String>[
    'folder',
    'wallet',
    'briefcase',
    'home',
    'lightbulb',
    'book',
  ];

  /// همهٔ پروژه‌ها به همراه تعداد آیتم‌های فعالشان.
  Future<List<Project>> all() async {
    final db = await _db;
    final rows = await db.rawQuery('''
      SELECT p.*,
        (SELECT COUNT(*) FROM items i
          WHERE i.project_id = p.id AND i.deleted_at IS NULL) AS item_count
      FROM projects p
      ORDER BY p.sort_order ASC, p.updated_at DESC
    ''');
    return rows.map(Project.fromMap).toList();
  }

  Future<Project?> byId(String id) async {
    final db = await _db;
    final rows = await db.query('projects', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    return Project.fromMap(rows.first);
  }

  Future<Project> create(String name) async {
    final db = await _db;
    final now = DateTime.now();
    final count = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM projects'),
        ) ??
        0;
    final project = Project(
      id: newId(),
      name: name.trim().isEmpty ? 'پروژهٔ بدون نام' : name.trim(),
      color: _colors[count % _colors.length],
      icon: _icons[count % _icons.length],
      sortOrder: count,
      createdAt: now,
      updatedAt: now,
    );
    await db.insert('projects', project.toMap());
    AppEvents.bump();
    return project;
  }

  Future<void> rename(String id, String name) async {
    final db = await _db;
    await db.update(
      'projects',
      {'name': name.trim(), 'updated_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
    AppEvents.bump();
  }

  Future<void> updateColor(String id, int color) async {
    final db = await _db;
    await db.update('projects', {'color': color}, where: 'id = ?', whereArgs: [id]);
    AppEvents.bump();
  }

  /// حذف پروژه. آیتم‌ها حذف نمی‌شوند، فقط بی‌پروژه می‌شوند
  /// (به لطف `ON DELETE SET NULL`).
  Future<void> delete(String id) async {
    final db = await _db;
    await db.delete('projects', where: 'id = ?', whereArgs: [id]);
    AppEvents.bump();
  }
}
