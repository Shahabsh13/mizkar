import 'dart:io';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:open_filex/open_filex.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/dates.dart';
import '../../../core/repeat.dart';
import '../../../core/services.dart';
import '../../../data/models/block.dart';
import '../../../data/models/file_record.dart';
import '../../../data/models/task.dart';
import '../../screens/file_preview_sheet.dart';
import 'sheet_editor.dart';
import 'sketch_canvas.dart';

/// یک بلوک در ویرایشگر، با ابزار ویرایش متناسب با نوعش.
class BlockEditorTile extends StatelessWidget {
  const BlockEditorTile({
    super.key,
    required this.block,
    required this.controller,
    required this.task,
    required this.onTextChanged,
    required this.onToggleTask,
    required this.onDataChanged,
    required this.onDelete,
    this.onPickDue,
    this.readOnly = false,
    this.handle,
    this.highlighted = false,
  });

  final Block block;
  final TextEditingController? controller;
  final Task? task;
  final ValueChanged<String> onTextChanged;
  final VoidCallback onToggleTask;
  final ValueChanged<Map<String, dynamic>> onDataChanged;
  final VoidCallback onDelete;

  /// انتخاب تاریخ/ساعت یادآور برای بلوک تسک.
  final VoidCallback? onPickDue;
  final bool readOnly;

  /// دستهٔ کشیدن برای جابه‌جایی بلوک؛ اگر ویرایشگر بدهد.
  final Widget? handle;

  /// بلوک تازه از یک تسک باز شده و چند لحظه برجسته می‌ماند.
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: highlighted
              ? const Color(0xFFB08A3E)
              : const Color(0xFFEDEBE5),
          width: highlighted ? 1.6 : 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (handle != null)
            Padding(padding: const EdgeInsets.only(top: 6), child: handle),
          Expanded(child: _content(context)),
          if (!readOnly)
            IconButton(
              visualDensity: VisualDensity.compact,
              iconSize: 16,
              color: const Color(0xFFB4B0A6),
              onPressed: onDelete,
              icon: const Icon(Icons.close),
            ),
        ],
      ),
    );
  }

  Widget _content(BuildContext context) {
    switch (block.kind) {
      case BlockKind.text:
        return TextField(
          controller: controller,
          readOnly: readOnly,
          maxLines: null,
          onChanged: onTextChanged,
          style: const TextStyle(fontSize: 14, height: 1.9),
          decoration: const InputDecoration(
            hintText: 'بنویسید…',
            filled: false,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            isDense: true,
            contentPadding: EdgeInsets.symmetric(vertical: 6),
          ),
        );

      case BlockKind.task:
        final done = task?.done ?? false;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Checkbox(
                value: done,
                onChanged: (_) => onToggleTask(),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: controller,
                    readOnly: readOnly,
                    maxLines: null,
                    onChanged: onTextChanged,
                    style: TextStyle(
                      fontSize: 14,
                      decoration: done
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'کار جدید…',
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                  if (onPickDue != null)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                        ),
                        onPressed: onPickDue,
                        icon: const Icon(Icons.alarm_add, size: 15),
                        label: Text(
                          task?.dueAt == null
                              ? 'زمان یادآور'
                              : '${DualDate.dueLabel(task!.dueAt)}'
                                    '${task?.repeats ?? false ? ' · ${RepeatRule.label(task!.repeatRule)}' : ''}',
                          style: const TextStyle(fontSize: 11.5),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        );

      case BlockKind.file:
        return _FileBlockView(block: block);

      case BlockKind.voice:
        return _VoiceBlockView(block: block);

      case BlockKind.link:
        return _LinkBlockView(block: block);

      case BlockKind.sheet:
        return SheetEditor(
          data: block.data,
          onChanged: onDataChanged,
          readOnly: readOnly,
        );

      case BlockKind.sketch:
        final raw = block.data['strokes'];
        final strokes = raw is List
            ? raw.map(SketchStroke.fromDynamic).toList()
            : <SketchStroke>[];
        return SketchCanvas(
          strokes: strokes,
          readOnly: readOnly,
          onChanged: (value) => onDataChanged({
            ...block.data,
            'strokes': value.map((stroke) => stroke.toJson()).toList(),
          }),
        );
    }
  }
}

class _FileBlockView extends StatefulWidget {
  const _FileBlockView({required this.block});

  final Block block;

  @override
  State<_FileBlockView> createState() => _FileBlockViewState();
}

class _FileBlockViewState extends State<_FileBlockView> {
  FileRecord? _record;
  File? _thumb;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final fileId = widget.block.fileId;
    if (fileId == null) return;
    final record = await Services.files.byId(fileId);
    if (record == null) return;
    File? thumb;
    if (Services.store.isImagePath(record.storedPath)) {
      thumb = await Services.store.thumbnailOf(record.storedPath);
    }
    if (!mounted) return;
    setState(() {
      _record = record;
      _thumb = thumb;
    });
  }

  @override
  Widget build(BuildContext context) {
    final name = (widget.block.data['name'] as String?) ??
        _record?.originalName ??
        'پیوست';
    final size = _record?.size;

    final row = Row(
      children: [
        Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(11),
          ),
          child: const Icon(Icons.insert_drive_file_outlined, size: 18),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              if (size != null)
                Text(
                  '${(size / 1024).toStringAsFixed(0)} کیلوبایت',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
          ),
        ),
        if (_record != null)
          IconButton(
            tooltip: 'باز کردن در برنامهٔ اصلی',
            icon: const Icon(Icons.open_in_new, size: 18),
            onPressed: () async {
              final file = await Services.store.absolute(_record!.storedPath);
              if (await file.exists()) {
                await OpenFilex.open(file.path);
              }
            },
          ),
      ],
    );

    final thumb = _thumb;
    if (thumb == null) return row;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GestureDetector(
          onTap: () {
            final record = _record;
            if (record != null) FilePreviewSheet.show(context, record);
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(
              thumb,
              height: 180,
              fit: BoxFit.cover,
              cacheHeight: 360,
            ),
          ),
        ),
        const SizedBox(height: 6),
        row,
      ],
    );
  }
}

class _LinkBlockView extends StatelessWidget {
  const _LinkBlockView({required this.block});

  final Block block;

  Future<void> _open(BuildContext context) async {
    final raw = (block.data['url'] as String?) ?? block.text;
    if (raw.isEmpty) return;
    final uri = Uri.tryParse(raw);
    if (uri == null) return;
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('برنامه‌ای برای باز کردن این لینک پیدا نشد')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final url = (block.data['url'] as String?) ?? block.text;
    final title = ((block.data['title'] as String?) ?? '').trim();
    final host = Uri.tryParse(url)?.host ?? url;

    return InkWell(
      onTap: () => _open(context),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(Icons.link, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title.isNotEmpty)
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  Text(
                    host,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const Icon(Icons.open_in_new, size: 16),
          ],
        ),
      ),
    );
  }
}

class _VoiceBlockView extends StatefulWidget {
  const _VoiceBlockView({required this.block});

  final Block block;

  @override
  State<_VoiceBlockView> createState() => _VoiceBlockViewState();
}

class _VoiceBlockViewState extends State<_VoiceBlockView> {
  final AudioPlayer _player = AudioPlayer();
  bool _playing = false;
  double _progress = 0;

  @override
  void initState() {
    super.initState();
    _player.playerStateStream.listen((state) {
      if (!mounted) return;
      setState(() => _playing = state.playing);
    });
    _player.positionStream.listen((position) {
      final total = _player.duration;
      if (!mounted) return;
      setState(() {
        _progress = total == null || total.inMilliseconds == 0
            ? 0
            : (position.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);
      });
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    final path = widget.block.audioPath;
    if (path == null) return;
    final file = File(path);
    if (!await file.exists()) return;
    if (_playing) {
      await _player.pause();
    } else {
      await _player.setFilePath(path);
      _player.play();
    }
  }

  @override
  Widget build(BuildContext context) {
    final durationMs = (widget.block.data['durationMs'] as num?)?.toInt() ?? 0;
    return Row(
      children: [
        IconButton.filledTonal(
          onPressed: _toggle,
          icon: Icon(_playing ? Icons.pause : Icons.play_arrow, size: 18),
        ),
        const SizedBox(width: 8),
        Expanded(child: _waveform(context)),
        if (durationMs > 0)
          Text(
            DualDate.persianDigits(
              '${(durationMs / 60000).floor()}:${((durationMs ~/ 1000) % 60).toString().padLeft(2, '0')}',
            ),
            style: Theme.of(context).textTheme.bodySmall,
          ),
      ],
    );
  }

  /// موج صدای ذخیره‌شده در زمان ضبط. بخش پخش‌شده پررنگ‌تر است.
  ///
  /// اگر بلوک قدیمی نمونه‌ای نداشته باشد، یک الگوی ثابت کشیده می‌شود تا
  /// ارتفاع ردیف ثابت بماند.
  Widget _waveform(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    final raw = widget.block.data['levels'];
    final levels = raw is List
        ? raw.whereType<num>().map((value) => value.toDouble()).toList()
        : const <double>[];

    return SizedBox(
      height: 24,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final count = (constraints.maxWidth / 5).floor().clamp(6, 60);
          final bars = <double>[];
          if (levels.isEmpty) {
            for (var i = 0; i < count; i++) {
              bars.add(0.3 + ((i * 7) % 15) / 25);
            }
          } else {
            final step = (levels.length / count).ceil().clamp(1, 1000);
            for (var i = 0; i < count; i++) {
              final start = i * step;
              if (start >= levels.length) break;
              final end = (start + step).clamp(start + 1, levels.length);
              var peak = 0.0;
              for (final value in levels.sublist(start, end)) {
                if (value > peak) peak = value;
              }
              bars.add(peak);
            }
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              for (var i = 0; i < bars.length; i++)
                Container(
                  width: 3,
                  height: 4 + bars[i].clamp(0.0, 1.0) * 18,
                  margin: const EdgeInsets.symmetric(horizontal: 1.1),
                  decoration: BoxDecoration(
                    color: color.withValues(
                      alpha: i / bars.length <= _progress ? 0.9 : 0.35,
                    ),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
