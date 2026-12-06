import 'package:sqflite/sqflite.dart';

import '../../core/app_events.dart';
import '../../core/utils.dart';
import '../../services/file_store_service.dart';
import '../../services/text_extraction_service.dart';
import '../db/app_database.dart';
import '../models/file_record.dart';

/// کتابخانهٔ فایل‌ها: کپی امن، استخراج متن و فهرست‌کردن.
class FileRepository {
  final FileStoreService _store = FileStoreService();
  final TextExtractionService _extraction = TextExtractionService();

  Future<Database> get _db => AppDatabase.instance.database;

  Future<List<FileRecord>> all() async {
    final db = await _db;
    final rows = await db.rawQuery('''
      SELECT f.*, i.title AS owner_title
      FROM files f
      LEFT JOIN items i ON i.id = f.item_id
      ORDER BY f.created_at DESC
    ''');
    return rows.map(FileRecord.fromMap).toList();
  }

  Future<FileRecord?> byId(String id) async {
    final db = await _db;
    final rows = await db.query('files', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    return FileRecord.fromMap(rows.first);
  }

  Future<List<FileRecord>> forItem(String itemId) async {
    final db = await _db;
    final rows = await db.query(
      'files',
      where: 'item_id = ?',
      whereArgs: [itemId],
      orderBy: 'created_at DESC',
    );
    return rows.map(FileRecord.fromMap).toList();
  }

  /// فایل را به حافظهٔ اپ کپی می‌کند، متنش را استخراج می‌کند و ایندکس می‌گذارد.
  Future<FileRecord> addFile({
    required String sourcePath,
    required String originalName,
    String? itemId,
  }) async {
    final db = await _db;
    final storedPath = await _store.importFile(sourcePath);
    final absolute = await _store.absolute(storedPath);
    final size = await absolute.length();
    final ext = extOf(originalName);
    final text = await _extraction.extract(absolute.path, ext);

    final record = FileRecord(
      id: newId(),
      itemId: itemId,
      originalName: originalName,
      storedPath: storedPath,
      ext: ext,
      size: size,
      extractedText: text,
      createdAt: DateTime.now(),
    );

    await db.insert('files', record.toMap());
    await db.delete('search_index', where: 'doc_id = ?', whereArgs: [record.id]);
    await db.insert('search_index', {
      'doc_id': record.id,
      'kind': 'file',
      'title': originalName,
      'body': text,
    });

    AppEvents.bump();
    return record;
  }

  /// اتصال یک فایل موجود به آیتم دیگر (بدون کپی مجدد).
  Future<void> attachToItem(String fileId, String? itemId) async {
    final db = await _db;
    await db.update(
      'files',
      {'item_id': itemId},
      where: 'id = ?',
      whereArgs: [fileId],
    );
    AppEvents.bump();
  }

  Future<void> delete(String id, {bool deleteFile = true}) async {
    final db = await _db;
    final record = await byId(id);
    await db.delete('files', where: 'id = ?', whereArgs: [id]);
    await db.delete('search_index', where: 'doc_id = ?', whereArgs: [id]);
    if (deleteFile && record != null) {
      await _store.delete(record.storedPath);
    }
    AppEvents.bump();
  }

  /// حذف فایل‌هایی که هیچ آیتمی مالکشان نیست (وقتی بلوک پیوست پاک می‌شود).
  Future<void> deleteOrphans(Set<String> keepIds) async {
    final db = await _db;
    final rows = await db.query('files', where: 'item_id IS NULL');
    for (final row in rows) {
      final id = row['id'] as String;
      if (keepIds.contains(id)) continue;
      await db.delete('files', where: 'id = ?', whereArgs: [id]);
      await db.delete('search_index', where: 'doc_id = ?', whereArgs: [id]);
      await _store.delete((row['stored_path'] as String?) ?? '');
    }
  }

  Future<int> totalBytes() => _store.totalBytes();
}
