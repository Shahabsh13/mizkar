import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:excel/excel.dart';
import 'package:path/path.dart' as p;

/// استخراج متن قابل‌جستجو از فایل‌ها.
///
/// این لایه عمداً بدون هیچ پلاگین بومی کار می‌کند: متن ساده/CSV/Markdown
/// مستقیم خوانده می‌شود، DOCX از `word/document.xml` داخل زیپ بیرون کشیده
/// می‌شود و XLSX با رمزگشای خودش پیمایش می‌شود.
///
/// **PDF** جای خالیِ شناخته‌شدهٔ این نسخه است: استخراج متن PDF بدون یک
/// کتابخانهٔ بومی (مانند PDFBox روی اندروید یا PDFKit روی iOS) قابل اتکا نیست.
/// تا زمانی که آن انتخاب انجام نشود، PDF فقط با نامش ایندکس می‌شود. جای اضافه
/// کردنش همین `_pdf` است.
class TextExtractionService {
  static const int maxChars = 200000;

  Future<String> extract(String filePath, String ext) async {
    try {
      switch (ext) {
        case 'txt':
        case 'md':
        case 'csv':
        case 'json':
        case 'log':
          return _plainText(filePath);
        case 'docx':
          return _docx(filePath);
        case 'xlsx':
        case 'xlsm':
          return _xlsx(filePath);
        case 'pdf':
          return _pdf(filePath);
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
    final bytes = await File(filePath).readAsBytes();
    final archive = ZipDecoder().decodeBytes(bytes);
    final entry = archive.files.firstWhere(
      (f) => f.name == 'word/document.xml',
      orElse: () => throw StateError('word/document.xml not found'),
    );
    final xml = utf8.decode(entry.content as List<int>, allowMalformed: true);

    // هر پاراگراف به یک خط تبدیل می‌شود و سپس تگ‌ها حذف می‌شوند.
    final withBreaks = xml
        .replaceAll('</w:p>', '\n')
        .replaceAll('<w:tab/>', '\t')
        .replaceAll('<w:br/>', '\n');
    final withoutTags = withBreaks.replaceAll(RegExp(r'<[^>]*>'), '');
    return _clip(_unescapeXml(withoutTags));
  }

  Future<String> _xlsx(String filePath) async {
    final bytes = await File(filePath).readAsBytes();
    final excel = Excel.decodeBytes(bytes);
    final buffer = StringBuffer();
    final sheets = excel.tables.keys.take(3);
    for (final sheetName in sheets) {
      final sheet = excel.tables[sheetName];
      if (sheet == null) continue;
      buffer.writeln(sheetName);
      for (final row in sheet.rows) {
        for (final cell in row) {
          final value = cell?.value;
          if (value != null) {
            buffer.write('$value ');
          }
        }
        buffer.writeln();
      }
    }
    return _clip(buffer.toString());
  }

  Future<String> _pdf(String filePath) async {
    // TODO: اتصال یک استخراج‌کنندهٔ بومی PDF در اینجا.
    return '';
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
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&apos;', "'");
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
