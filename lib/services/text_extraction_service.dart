import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import 'package:pdfrx/pdfrx.dart';

import 'xlsx_reader.dart';

/// استخراج متن قابل‌جستجو از فایل‌ها.
///
/// این لایه عمداً بدون هیچ پلاگین بومی کار می‌کند: متن ساده/CSV/Markdown
/// مستقیم خوانده می‌شود، DOCX از `word/document.xml` داخل زیپ بیرون کشیده
/// می‌شود و XLSX با خوانندهٔ خودمان پیمایش می‌شود.
///
/// **PDF** با `pdfrx` خوانده می‌شود (موتور PDFium، همان کتابخانه‌ای که
/// مرورگر کروم برای نمایش PDF دارد). اگر صفحه متن نداشته باشد (PDF اسکن‌شده)
/// خالی برمی‌گردد و فایل فقط با نامش ایندکس می‌شود؛ تشخیص متن از تصویر کاری
/// جدا و سنگین است و این‌جا انجام نمی‌شود.
class TextExtractionService {
  static const int maxChars = 200000;

  /// سقف خواندن شیت برای استخراج متن؛ متن نهایی هم به [maxChars] بریده می‌شود.
  static const int maxRows = 5000;
  static const int maxColumns = 64;

  Future<String> extract(String filePath, String ext) async {
    try {
      switch (ext) {
        case 'txt':
        case 'md':
        case 'csv':
        case 'json':
        case 'log':
          return await _plainText(filePath);
        case 'docx':
          return await _docx(filePath);
        case 'xlsx':
        case 'xlsm':
          return await _xlsx(filePath);
        case 'pdf':
          return await _pdf(filePath);
        default:
          return '';
      }
    } catch (error) {
      // استخراج متن هرگز نباید افزودن فایل را خراب کند.
      return '';
    }
  }

  Future<String> _plainText(String filePath) async {
    final bytes = await File(filePath).readAsBytes();
    final text = utf8.decode(bytes, allowMalformed: true);
    return _clip(text);
  }

  Future<String> _docx(String filePath) async {
    final entries = await _zipEntries(filePath);
    final entry = entries['word/document.xml'];
    if (entry == null) return '';
    final xml = utf8.decode(entry, allowMalformed: true);

    // هر پاراگراف به یک خط تبدیل می‌شود و سپس تگ‌ها حذف می‌شوند.
    final withBreaks = xml
        .replaceAll('</w:p>', '\n')
        .replaceAll('<w:tab/>', '\t')
        .replaceAll('<w:br/>', '\n')
        .replaceAll('<w:cr/>', '\n');
    final withoutTags = withBreaks.replaceAll(RegExp(r'<[^>]*>'), '');
    return _clip(_unescapeXml(withoutTags));
  }

  /// متن همهٔ شیت‌ها: نام شیت و بعد هر ردیف در یک خط.
  Future<String> _xlsx(String filePath) async {
    final bytes = await File(filePath).readAsBytes();
    final tables = parseXlsxTables({
      'bytes': bytes,
      'maxRows': maxRows,
      'maxColumns': maxColumns,
    });

    final buffer = StringBuffer();
    for (final table in tables) {
      final rows = (table['rows'] as List).cast<List<String>>();
      if (rows.isEmpty) continue;
      buffer.writeln(table['name'] as String? ?? '');
      for (final row in rows) {
        final line = row.where((cell) => cell.trim().isNotEmpty).join(' ');
        if (line.isEmpty) continue;
        buffer.writeln(line);
        if (buffer.length >= maxChars) break;
      }
    }
    return _clip(buffer.toString());
  }

  Future<Map<String, List<int>>> _zipEntries(String filePath) async {
    final bytes = await File(filePath).readAsBytes();
    final archive = ZipDecoder().decodeBytes(bytes);
    final entries = <String, List<int>>{};
    for (final file in archive.files) {
      if (!file.isFile) continue;
      entries[file.name] = file.content;
    }
    return entries;
  }

  /// متن همهٔ صفحه‌های PDF تا سقف [maxChars].
  ///
  /// PDF رمزدار باز نمی‌شود؛ در آن حالت خالی برمی‌گردد تا افزودن فایل خراب نشود.
  Future<String> _pdf(String filePath) async {
    PdfDocument? document;
    try {
      await pdfrxFlutterInitialize();
      document = await PdfDocument.openFile(filePath);
      final buffer = StringBuffer();
      for (final page in document.pages) {
        if (buffer.length >= maxChars) break;
        final text = await page.loadText();
        final full = text?.fullText.trim() ?? '';
        if (full.isEmpty) continue;
        buffer.writeln(full);
      }
      return _clip(buffer.toString());
    } catch (_) {
      return '';
    } finally {
      await document?.dispose();
    }
  }

  String _clip(String text) {
    final normalized = text
        .replaceAll(RegExp(r'[ \t]+'), ' ')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
    if (normalized.length <= maxChars) return normalized;
    return normalized.substring(0, maxChars);
  }

  String _unescapeXml(String input) {
    return input
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&apos;', "'")
        .replaceAll('&amp;', '&');
  }

  /// برچسب‌گذاری ساده برای فایل‌های ناشناخته.
  String extensionBadge(String name) => extOfName(name).toUpperCase();

  String extOfName(String name) {
    final dot = name.lastIndexOf('.');
    return dot == -1 ? '' : name.substring(dot + 1);
  }

  /// نامی امن برای توضیح فرمت در UI.
  String describe(String path) => p.basename(path);
}
