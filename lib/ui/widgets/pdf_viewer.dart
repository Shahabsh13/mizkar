import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';

import '../../core/dates.dart';
import '../../core/services.dart';
import '../../data/models/file_record.dart';

/// پیش‌نمایش PDF داخل برنامه.
///
/// صفحه‌ها با رندر بومی (PdfRenderer اندروید / PDFKit iOS) به تصویر تبدیل
/// می‌شوند. رندر تنبل و با کش محدود است تا فایل‌های چندصدصفحه‌ای حافظه را
/// نخورند. اگر رندر شکست بخورد، پیام جایگزین نشان داده می‌شود و کاربر از
/// دکمهٔ «باز کردن در برنامهٔ اصلی» استفاده می‌کند.
class PdfPreview extends StatefulWidget {
  const PdfPreview({
    super.key,
    required this.record,
    this.height = 380,
    this.maxPages = 300,
  });

  final FileRecord record;
  final double height;
  final int maxPages;

  @override
  State<PdfPreview> createState() => _PdfPreviewState();
}

class _PdfPreviewState extends State<PdfPreview> {
  PdfDocument? _document;
  int _pageCount = 0;
  int _current = 0;
  String? _error;

  final Map<int, Uint8List> _cache = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _cache.clear();
    _document?.close();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final file = await Services.store.absolute(widget.record.storedPath);
      if (!await file.exists()) {
        throw StateError('missing file');
      }
      final document = await PdfDocument.openFile(file.path);
      if (!mounted) {
        await document.close();
        return;
      }
      setState(() {
        _document = document;
        _pageCount = document.pagesCount > widget.maxPages
            ? widget.maxPages
            : document.pagesCount;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'نمایش این PDF در برنامه ممکن نشد');
    }
  }

  Future<Uint8List?> _renderPage(int index) async {
    final cached = _cache[index];
    if (cached != null) return cached;

    final document = _document;
    if (document == null) return null;

    try {
      final page = await document.getPage(index + 1);
      final image = await page.render(
        width: page.width * 1.8,
        height: page.height * 1.8,
        format: PdfPageImageFormat.jpeg,
      );
      await page.close();
      final bytes = image?.bytes;
      if (bytes == null) return null;

      // کش کوچک نگه داشته می‌شود تا حافظه با ورق زدن رشد نکند.
      if (_cache.length > 5) _cache.clear();
      _cache[index] = bytes;
      return bytes;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return _fallback(context, _error!);
    }
    if (_document == null) {
      return const SizedBox(
        height: 140,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: widget.height,
          decoration: BoxDecoration(
            color: const Color(0xFFF1EFE9),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFEDEBE5)),
          ),
          clipBehavior: Clip.antiAlias,
          child: PageView.builder(
            itemCount: _pageCount,
            onPageChanged: (index) => setState(() => _current = index),
            itemBuilder: (context, index) {
              return FutureBuilder<Uint8List?>(
                future: _renderPage(index),
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    );
                  }
                  final bytes = snapshot.data;
                  if (bytes == null) {
                    return Center(
                      child: Text(
                        'نمایش صفحه ناموفق بود',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    );
                  }
                  return Padding(
                    padding: const EdgeInsets.all(8),
                    child: Image.memory(bytes, fit: BoxFit.contain),
                  );
                },
              );
            },
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Text(
              'صفحهٔ ${DualDate.persianDigits('${_current + 1}')} از '
              '${DualDate.persianDigits('$_pageCount')}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const Spacer(),
            Text(
              'برای جابه‌جایی بکشید',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ],
    );
  }

  Widget _fallback(BuildContext context, String message) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDEBE5)),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.picture_as_pdf_outlined,
            size: 32,
            color: Color(0xFFB4B0A6),
          ),
          const SizedBox(height: 8),
          Text(message, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
