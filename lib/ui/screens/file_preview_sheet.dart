import 'dart:io';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:open_filex/open_filex.dart';

import '../../core/services.dart';
import '../../core/utils.dart';
import '../../data/models/file_record.dart';
import '../widgets/office_viewer.dart';
import '../widgets/pdf_viewer.dart';

/// پیش‌نمایش سریع فایل داخل برنامه.
///
/// تصویر و صوت کاملاً درون‌برنامه‌ای نمایش داده می‌شوند. برای PDF و اسناد
/// آفیس، دکمهٔ «باز کردن در برنامهٔ اصلی» مسیر اصلی است؛ رندر کامل آفیس بدون
/// کتابخانهٔ سنگین و ناسازگار ممکن نیست.
class FilePreviewSheet extends StatefulWidget {
  const FilePreviewSheet({super.key, required this.record});

  final FileRecord record;

  static Future<void> show(BuildContext context, FileRecord record) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FilePreviewSheet(record: record),
    );
  }

  @override
  State<FilePreviewSheet> createState() => _FilePreviewSheetState();
}

class _FilePreviewSheetState extends State<FilePreviewSheet> {
  final AudioPlayer _player = AudioPlayer();
  String? _absolutePath;
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    _resolve();
    _player.playerStateStream.listen((state) {
      if (mounted) setState(() => _playing = state.playing);
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _resolve() async {
    final file = await Services.store.absolute(widget.record.storedPath);
    if (mounted) setState(() => _absolutePath = file.path);
  }

  Future<void> _openExternal() async {
    if (_absolutePath == null) return;
    await OpenFilex.open(_absolutePath!);
  }

  Future<void> _toggleAudio() async {
    if (_absolutePath == null) return;
    if (_playing) {
      await _player.pause();
    } else {
      await _player.setFilePath(_absolutePath!);
      _player.play();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ext = widget.record.ext;
    final group = extGroupOf(ext);

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.35,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, controller) {
        return Container(
          decoration: const BoxDecoration(
            color: Color(0xFFFBFAF7),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: ListView(
            controller: controller,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCD8CE),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                widget.record.originalName,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                '${ext.isEmpty ? 'فایل' : ext.toUpperCase()} · '
                '${formatBytes(widget.record.size)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              _preview(group),
              const SizedBox(height: 16),
              if (widget.record.extractedText.trim().isNotEmpty &&
                  group != 'word' &&
                  group != 'excel') ...[
                Text(
                  'متن استخراج‌شده (قابل جستجو)',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 6),
                Container(
                  constraints: const BoxConstraints(maxHeight: 160),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFEDEBE5)),
                  ),
                  child: SingleChildScrollView(
                    child: Text(
                      widget.record.extractedText,
                      style: const TextStyle(fontSize: 12, height: 1.8),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: _openExternal,
                icon: const Icon(Icons.open_in_new, size: 18),
                label: const Text('باز کردن در برنامهٔ اصلی'),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _preview(String group) {
    if (_absolutePath == null) {
      return const SizedBox(
        height: 120,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final file = File(_absolutePath!);
    if (group == 'image') {
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Image.file(file, fit: BoxFit.contain),
      );
    }

    if (group == 'audio' || group == 'video') {
      return Center(
        child: IconButton.filled(
          iconSize: 34,
          padding: const EdgeInsets.all(20),
          onPressed: _toggleAudio,
          icon: Icon(_playing ? Icons.pause : Icons.play_arrow),
        ),
      );
    }

    if (group == 'pdf') {
      return PdfPreview(record: widget.record);
    }

    if (group == 'excel') {
      return XlsxViewer(record: widget.record);
    }

    if (group == 'word') {
      return WordTextView(record: widget.record);
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 26),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDEBE5)),
      ),
      child: Column(
        children: [
          Icon(
            group == 'pdf'
                ? Icons.picture_as_pdf_outlined
                : Icons.description_outlined,
            size: 34,
            color: const Color(0xFFB4B0A6),
          ),
          const SizedBox(height: 10),
          Text(
            group == 'pdf'
                ? 'پیش‌نمایش کامل PDF در برنامهٔ اصلی'
                : 'پیش‌نمایش کامل آفیس در برنامهٔ اصلی',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
