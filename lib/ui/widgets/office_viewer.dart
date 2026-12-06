import 'dart:io';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/services.dart';
import '../../data/models/file_record.dart';

/// نمایشگر سبک اکسل داخل برنامه.
///
/// فقط‌خواندنی، بدون رندر کامل Office و بدون پکیج سنگین: همان `excel`
/// که برای استخراج متن استفاده می‌شود، اینجا هم فرمول‌ها را به متن ساده
/// تبدیل می‌کند. تعداد ردیف/ستون سقف دارد تا فایل‌های بزرگ حافظه را نخورند.
class XlsxViewer extends StatefulWidget {
  const XlsxViewer({
    super.key,
    required this.record,
    this.maxRows = 200,
    this.maxColumns = 25,
    this.height = 300,
  });

  final FileRecord record;
  final int maxRows;
  final int maxColumns;
  final double height;

  @override
  State<XlsxViewer> createState() => _XlsxViewerState();
}

class _XlsxViewerState extends State<XlsxViewer> {
  List<Map<String, dynamic>>? _sheets;
  String? _error;
  int _selected = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final file = await Services.store.absolute(widget.record.storedPath);
      if (!await file.exists()) {
        throw StateError('file missing');
      }
      final bytes = await file.readAsBytes();
      final sheets = await compute(_parseXlsx, <String, dynamic>{
        'bytes': bytes.toList(),
        'maxRows': widget.maxRows + 1,
        'maxColumns': widget.maxColumns,
      });
      if (!mounted) return;
      setState(() => _sheets = sheets);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'خواندن فایل ممکن نشد');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return _placeholder(context, _error!);
    }
    final sheets = _sheets;
    if (sheets == null) {
      return const SizedBox(
        height: 120,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (sheets.isEmpty) {
      return _placeholder(context, 'شیتی در این فایل نبود');
    }

    final safeIndex = _selected.clamp(0, sheets.length - 1);
    final sheet = sheets[safeIndex];
    final rows = (sheet['rows'] as List).cast<List<String>>();
    final total = sheet['total'] as int;

    final columnCount = rows.fold<int>(
      0,
      (max, row) => row.length > max ? row.length : max,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (sheets.length > 1)
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: sheets.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (context, index) => ChoiceChip(
                label: Text(
                  (sheets[index]['name'] as String?) ?? 'شیت ${index + 1}',
                  style: const TextStyle(fontSize: 11.5),
                ),
                selected: index == safeIndex,
                onSelected: (_) => setState(() => _selected = index),
              ),
            ),
          ),
        if (sheets.length > 1) const SizedBox(height: 6),
        Container(
          height: widget.height,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFEDEBE5)),
          ),
          clipBehavior: Clip.antiAlias,
          child: rows.isEmpty
              ? const Center(child: Text('خالی'))
              : SingleChildScrollView(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      headingRowHeight: 34,
                      dataRowMinHeight: 28,
                      dataRowMaxHeight: 34,
                      horizontalMargin: 12,
                      columnSpacing: 22,
                      headingRowColor: MaterialStateProperty.all(
                        const Color(0xFFF4F2EC),
                      ),
                      columns: [
                        for (var i = 0; i < columnCount; i++)
                          DataColumn(
                            label: Text(
                              _columnName(i),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                      rows: [
                        for (var r = 0; r < rows.length; r++)
                          DataRow(
                            color: r.isEven
                                ? null
                                : MaterialStateProperty.all(
                                    const Color(0xFFFBFAF7),
                                  ),
                            cells: [
                              for (var c = 0; c < columnCount; c++)
                                DataCell(
                                  Text(
                                    c < rows[r].length ? rows[r][c] : '',
                                    style: const TextStyle(fontSize: 11.5),
                                  ),
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
        ),
        const SizedBox(height: 6),
        Text(
          total > rows.length
              ? 'نمایش ${rows.length} ردیف از $total — برای جدول کامل، فایل را در Excel باز کنید'
              : '${rows.length} ردیف',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _placeholder(BuildContext context, String message) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDEBE5)),
      ),
      child: Center(
        child: Text(message, style: Theme.of(context).textTheme.bodySmall),
      ),
    );
  }

  String _columnName(int index) {
    var name = '';
    var value = index;
    do {
      name = String.fromCharCode(65 + (value % 26)) + name;
      value = value ~/ 26 - 1;
    } while (value >= 0);
    return name;
  }
}

/// خواندن XLSX در ایزوله تا رابط کاربری روی فایل بزرگ فریز نکند.
List<Map<String, dynamic>> _parseXlsx(Map<String, dynamic> args) {
  final bytes = (args['bytes'] as List).cast<int>();
  final maxRows = args['maxRows'] as int;
  final maxColumns = args['maxColumns'] as int;

  final excel = Excel.decodeBytes(bytes);
  final result = <Map<String, dynamic>>[];

  for (final entry in excel.tables.entries) {
    final rows = <List<String>>[];
    final source = entry.value.rows;
    for (var r = 0; r < source.length && r < maxRows; r++) {
      final cells = <String>[];
      final row = source[r];
      for (var c = 0; c < row.length && c < maxColumns; c++) {
        cells.add(_cellText(row[c]?.value));
      }
      rows.add(cells);
    }
    result.add({
      'name': entry.key,
      'rows': rows,
      'total': source.length,
    });
  }

  return result;
}

/// تبدیل امن مقدار سلول به متن.
///
/// از `dynamic` استفاده می‌کند چون نوع دقیق مقادیر بین نسخه‌های ۴.x پکیج
/// `excel` تفاوت دارد؛ هدف فقط نمایش است، نه محاسبه.
String _cellText(dynamic value) {
  if (value == null) return '';
  try {
    dynamic inner = value;
    if (value is CellValue) {
      inner = (value as dynamic).value;
    }
    if (inner == null) return '';
    if (inner is String || inner is num || inner is bool) {
      return '$inner';
    }
    final text = (inner as dynamic).text;
    if (text is String) return text;
    return '$inner';
  } catch (_) {
    return '$value';
  }
}

/// نمایش سادهٔ متن سند Word (پاراگراف‌به‌پاراگراف) از متن استخراج‌شده.
class WordTextView extends StatelessWidget {
  const WordTextView({
    super.key,
    required this.record,
    this.maxHeight = 280,
  });

  final FileRecord record;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final text = record.extractedText.trim();
    if (text.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 22),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFEDEBE5)),
        ),
        child: Text(
          'متن این سند استخراج نشد. برای مشاهده، در Word باز کنید.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      );
    }

    final paragraphs = text
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .take(120)
        .toList();

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDEBE5)),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final paragraph in paragraphs)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  paragraph,
                  style: const TextStyle(fontSize: 12.5, height: 1.9),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// خواندن مستقیم یک فایل اکسل از مسیر (برای استفادهٔ آینده در ویرایشگر).
Future<List<List<String>>> readSheetRows(
  String absolutePath, {
  int maxRows = 100,
}) async {
  final bytes = await File(absolutePath).readAsBytes() as Uint8List;
  final parsed = await compute(_parseXlsx, <String, dynamic>{
    'bytes': bytes.toList(),
    'maxRows': maxRows,
    'maxColumns': 25,
  });
  if (parsed.isEmpty) return const [];
  return (parsed.first['rows'] as List).cast<List<String>>();
}
