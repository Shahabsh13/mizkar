import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/utils.dart';

/// مدیریت فایل‌های داخل حافظهٔ ایزولهٔ اپ.
///
/// فایل‌ها هرگز در گالری یا پوشهٔ دانلود قرار نمی‌گیرند: در
/// `ApplicationSupport/files/<yyyy>/<mm>/` کپی می‌شوند و فایل اصلی دست
/// نمی‌خورد.
class FileStoreService {
  Future<Directory> _root() async {
    final support = await getApplicationSupportDirectory();
    final dir = Directory(p.join(support.path, 'files'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// کپی فایل به حافظهٔ اپ و برگرداندن مسیر نسبی.
  Future<String> importFile(String sourcePath) async {
    final root = await _root();
    final now = DateTime.now();
    final sub = Directory(
      p.join(root.path, '${now.year}', now.month.toString().padLeft(2, '0')),
    );
    if (!await sub.exists()) {
      await sub.create(recursive: true);
    }

    final ext = extOf(sourcePath);
    final storedName = '${newId()}${ext.isEmpty ? '' : '.$ext'}';
    final destination = p.join(sub.path, storedName);

    await File(sourcePath).copy(destination);

    return p.relative(destination, from: root.path);
  }

  Future<File> absolute(String storedPath) async {
    final root = await _root();
    return File(p.join(root.path, storedPath));
  }

  Future<void> delete(String storedPath) async {
    final file = await absolute(storedPath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<int> totalBytes() async {
    final root = await _root();
    var total = 0;
    await for (final entity in root.list(recursive: true)) {
      if (entity is File) total += await entity.length();
    }
    return total;
  }

  /// پوشهٔ فایل‌ها برای زیپ‌شدن در بکاپ.
  Future<String> rootPath() async => (await _root()).path;
}

/// کپی امن فایل دیتابیس برای بکاپ یا بازیابی.
Future<void> copyFileSafely(String from, String to) async {
  final source = File(from);
  if (!await source.exists()) {
    throw StateError('فایل مبدأ پیدا نشد: $from');
  }
  await source.copy(to);
  for (final suffix in ['-wal', '-shm']) {
    final side = File('$to$suffix');
    if (await side.exists()) {
      await side.delete();
    }
  }
}
