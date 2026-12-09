import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:image/image.dart' as img;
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

  static const Set<String> _webpExts = {'jpg', 'jpeg', 'png', 'bmp', 'gif'};

  /// بزرگ‌ترین ضلع تصویر بعد از تبدیل؛ عکس گوشی بزرگ‌تر لازم ندارد.
  static const int _webpMaxSide = 2400;

  static const int _webpQuality = 80;

  /// تبدیل تصویر به WebP هنگام ورود.
  ///
  /// اگر تبدیل ممکن نباشد (فرمت ناشناخته، خطای رمزگشایی، یا خروجی بزرگ‌تر از
  /// فایل اصلی) `null` برمی‌گردد و فایل اصلی بدون تغییر کپی می‌شود.
  Future<({String storedPath, int size, String name})?> importAsWebp({
    required String sourcePath,
    required String originalName,
  }) async {
    if (!_webpExts.contains(extOf(originalName).toLowerCase())) return null;
    try {
      final bytes = await File(sourcePath).readAsBytes();
      final decoded = img.decodeImage(bytes);
      if (decoded == null) return null;

      final longest = decoded.width > decoded.height
          ? decoded.width
          : decoded.height;
      final resized = longest > _webpMaxSide
          ? img.copyResize(
              decoded,
              width: decoded.width >= decoded.height ? _webpMaxSide : null,
              height: decoded.height > decoded.width ? _webpMaxSide : null,
              interpolation: img.Interpolation.average,
            )
          : decoded;

      final encoded = img.encodeWebP(
        resized,
        lossless: false,
        quality: _webpQuality,
        method: 4,
      );
      // اگر کوچک‌تر نشد، تبدیل بی‌فایده است.
      if (encoded.length >= bytes.length) return null;

      final root = await _root();
      final now = DateTime.now();
      final sub = Directory(
        p.join(root.path, '${now.year}', now.month.toString().padLeft(2, '0')),
      );
      if (!await sub.exists()) {
        await sub.create(recursive: true);
      }
      final target = File(p.join(sub.path, '${newId()}.webp'));
      await target.writeAsBytes(encoded, flush: true);

      return (
        storedPath: p.relative(target.path, from: root.path),
        size: encoded.length,
        name:
            '${p.basenameWithoutExtension(originalName)}'
            '.webp',
      );
    } catch (_) {
      return null;
    }
  }

  /// اثر انگشت SHA-256 فایل، بدون خواندن کل فایل در حافظه.
  Future<String> hashOf(String absolutePath) async {
    final file = File(absolutePath);
    if (!await file.exists()) return '';
    final digest = await sha256.bind(file.openRead()).first;
    return digest.toString();
  }

  static const Set<String> _imageExts = {
    'jpg',
    'jpeg',
    'png',
    'webp',
    'gif',
    'bmp',
    'heic',
  };

  bool isImagePath(String path) {
    final ext = p.extension(path).replaceFirst('.', '').toLowerCase();
    return _imageExts.contains(ext);
  }

  /// تصویر کوچک کش‌شده برای نمایش سریع در سند و کتابخانه.
  ///
  /// در `support/thumbs/` با نام هش مسیر ذخیره می‌شود: یک بار ساخته و بعد
  /// فقط خوانده می‌شود، تا هر بار باز کردن سند کل تصویر رمزگشایی نشود.
  Future<File?> thumbnailOf(String storedPath, {int width = 480}) async {
    if (!isImagePath(storedPath)) return null;
    try {
      final source = await absolute(storedPath);
      if (!await source.exists()) return null;

      final support = await getApplicationSupportDirectory();
      final dir = Directory(p.join(support.path, 'thumbs'));
      if (!await dir.exists()) await dir.create(recursive: true);

      final key = sha1.convert(utf8.encode(storedPath)).toString();
      final target = File(p.join(dir.path, '$key.jpg'));
      if (await target.exists()) return target;

      final decoded = img.decodeImage(await source.readAsBytes());
      if (decoded == null) return null;
      final resized = decoded.width > width
          ? img.copyResize(
              decoded,
              width: width,
              interpolation: img.Interpolation.average,
            )
          : decoded;
      await target.writeAsBytes(img.encodeJpg(resized, quality: 78), flush: true);
      return target;
    } catch (_) {
      return null;
    }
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

  /// پاک کردن تصویر کوچک مربوط به یک فایل (وقتی فایل حذف می‌شود).
  Future<void> deleteThumbnail(String storedPath) async {
    try {
      final support = await getApplicationSupportDirectory();
      final key = sha1.convert(utf8.encode(storedPath)).toString();
      final target = File(p.join(support.path, 'thumbs', '$key.jpg'));
      if (await target.exists()) await target.delete();
    } catch (_) {}
  }

  Future<Directory> _thumbsDir() async {
    final support = await getApplicationSupportDirectory();
    return Directory(p.join(support.path, 'thumbs'));
  }

  /// حجم کش تصاویر بندانگشتی.
  Future<int> thumbnailBytes() async {
    final dir = await _thumbsDir();
    if (!await dir.exists()) return 0;
    var total = 0;
    await for (final entity in dir.list()) {
      if (entity is File) total += await entity.length();
    }
    return total;
  }

  /// پاک کردن کش بندانگشتی‌ها؛ دفعهٔ بعد خودکار ساخته می‌شوند.
  /// حجم آزادشده برمی‌گردد.
  Future<int> clearThumbnails() async {
    final dir = await _thumbsDir();
    if (!await dir.exists()) return 0;
    var freed = 0;
    await for (final entity in dir.list()) {
      if (entity is! File) continue;
      freed += await entity.length();
      await entity.delete();
    }
    return freed;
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
