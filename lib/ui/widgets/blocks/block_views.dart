import 'dart:io';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:open_filex/open_filex.dart';

import '../../../core/dates.dart';
import '../../../core/services.dart';
import '../../../data/models/block.dart';
import '../../../data/models/file_record.dart';
import '../../../data/models/task.dart';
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

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDEBE5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
                              : DualDate.dueLabel(task!.dueAt),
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

      case BlockKind.sheet:
        return SheetEditor(
          data: block.data,
          onChanged: onDataChanged,
          readOnly: readOnly,
        );

      case BlockKind.sketch:
        final raw = block.data['strokes'];
        final strokes = raw is List
            ? raw
                  .whereType<List>()
                  .map(
                    (stroke) =>
                        stroke.map((value) => (value as num).toDouble()).toList(),
                  )
                  .toList()
            : <List<double>>[];
        return SketchCanvas(
          strokes: strokes,
          readOnly: readOnly,
          onChanged: (value) => onDataChanged({...block.data, 'strokes': value}),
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

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final fileId = widget.block.fileId;
    if (fileId == null) return;
    final record = await Services.files.byId(fileId);
    if (mounted) setState(() => _record = record);
  }

  @override
  Widget build(BuildContext context) {
    final name = (widget.block.data['name'] as String?) ??
        _record?.originalName ??
        'پیوست';
    final size = _record?.size;

    return Row(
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

  @override
  void initState() {
    super.initState();
    _player.playerStateStream.listen((state) {
      if (!mounted) return;
      setState(() => _playing = state.playing);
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
        Expanded(
          child: Row(
            children: List.generate(22, (index) {
              final height = 4.0 + ((index * 7) % 15);
              return Container(
                width: 3,
                height: height,
                margin: const EdgeInsets.symmetric(horizontal: 1.4),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(2),
                ),
              );
            }),
          ),
        ),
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
}
