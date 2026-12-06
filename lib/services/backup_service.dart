import 'dart:io';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/utils.dart';
import '../data/db/app_database.dart';
import '../data/repositories/search_repository.dart';
import 'file_store_service.dart';

/// پشتیبان‌گیری یک‌کلیکی.
///
/// ساختار زیپ: `mizkar.db` در ریشه و همهٔ فایل‌ها زیر `files/`. چون داده
/// محلی است و جای دیگری ندارد، این قابلیت بخشی از پایهٔ معماری است، نه یک
/// امکان تجملی آخر کار.
class BackupService {
  static const String manifestName = 'backup.json';

  Future<File> createBackup() async {
    await AppDatabase.instance.checkpoint();

    final dbPath = await AppDatabase.instance.databasePath;
    final dbBytes = await File(dbPath).readAsBytes();

    final archive = Archive();
    archive.addFile(ArchiveFile('mizkar.db', dbBytes.length, dbBytes));

    final root = await FileStoreService().rootPath();
    final filesDir = Directory(root);
    if (await filesDir.exists()) {
      await for (final entity in filesDir.list(recursive: true)) {
        if (entity is! File) continue;
        final relative = p.relative(entity.path, from: root);
        final bytes = await entity.readAsBytes();
        archive.addFile(
          ArchiveFile('files/$relative', bytes.length, bytes),
        );
      }
    }

    final encoded = ZipEncoder().encode(archive);
    if (encoded == null) {
      throw StateError('ساخت فایل پشتیبان ناموفق بود');
    }

    final dir = await _backupDir();
    final stamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;
    final file = File(p.join(dir.path, 'mizkar-backup-$stamp.zip'));
    await file.writeAsBytes(encoded, flush: true);
    return file;
  }

  Future<List<File>> backups() async {
    final dir = await _backupDir();
    final files = <File>[];
    await for (final entity in dir.list()) {
      if (entity is File && entity.path.endsWith('.zip')) {
        files.add(entity);
      }
    }
    files.sort((a, b) => b.path.compareTo(a.path));
    return files;
  }

  /// بازیابی از زیپ. دیتابیس بسته و جایگزین می‌شود، پوشهٔ فایل‌ها بازنویسی
  /// و ایندکس جستجو از نو ساخته می‌شود.
  Future<void> restoreFrom(File zipFile) async {
    final bytes = await zipFile.readAsBytes();
    final archive = ZipDecoder().decodeBytes(bytes);

    final dbEntry = archive.files.firstWhere(
      (f) => f.name == 'mizkar.db',
      orElse: () => throw StateError('فایل پشتیبان معتبر نیست'),
    );

    final temp = await getTemporaryDirectory();
    final tempDb = File(p.join(temp.path, 'restore-${newId()}.db'));
    await tempDb.writeAsBytes(dbEntry.content as List<int>, flush: true);

    await AppDatabase.instance.close();
    await AppDatabase.instance.replaceDatabaseFile(tempDb.path);

    final support = await getApplicationSupportDirectory();
    final filesDir = Directory(p.join(support.path, 'files'));
    if (await filesDir.exists()) {
      await filesDir.delete(recursive: true);
    }
    await filesDir.create(recursive: true);

    for (final entry in archive.files) {
      if (!entry.name.startsWith('files/') || entry.isFile == false) continue;
      final target = File(
        p.join(filesDir.path, entry.name.substring('files/'.length)),
      );
      await target.parent.create(recursive: true);
      await target.writeAsBytes(entry.content as List<int>, flush: true);
    }

    // دیتابیس تازه باز می‌شود و ایندکس FTS از محتوای واقعی بازسازی می‌گردد.
    await AppDatabase.instance.database;
    await SearchRepository().rebuildAll();
    if (await tempDb.exists()) await tempDb.delete();
  }

  Future<void> deleteBackup(File file) async {
    if (await file.exists()) await file.delete();
  }

  Future<Directory> _backupDir() async {
    final support = await getApplicationSupportDirectory();
    final dir = Directory(p.join(support.path, 'backups'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }
}
