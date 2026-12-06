import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../core/dates.dart';
import '../../core/services.dart';
import '../../core/utils.dart';
import '../../data/models/block.dart';
import '../../data/models/item.dart';
import '../../data/models/task.dart';
import '../widgets/blocks/block_views.dart';
import '../widgets/common.dart';

Future<void> openItemEditor(BuildContext context, Item item) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => ItemEditorScreen(item: item)),
  );
}

/// ویرایشگر سند پویا: متن، تسک، پیوست، شیت، ویس و طرح.
class ItemEditorScreen extends StatefulWidget {
  const ItemEditorScreen({super.key, required this.item});

  final Item item;

  @override
  State<ItemEditorScreen> createState() => _ItemEditorScreenState();
}

class _ItemEditorScreenState extends State<ItemEditorScreen> {
  late final TextEditingController _title =
      TextEditingController(text: widget.item.title);
  late Item _item = widget.item;

  final List<Block> _blocks = [];
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, Task> _tasks = {};

  bool _loading = true;
  bool _saving = false;
  bool _pinned = false;

  @override
  void initState() {
    super.initState();
    _pinned = widget.item.isPinned;
    _load();
  }

  @override
  void dispose() {
    _title.dispose();
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final blocks = await Services.items.blocksOf(_item.id);
    final tasks = await Services.tasks.byItem(_item.id);
    if (!mounted) return;
    setState(() {
      _blocks
        ..clear()
        ..addAll(blocks);
      _tasks.clear();
      for (final task in tasks) {
        if (task.blockId != null) _tasks[task.blockId!] = task;
      }
      _loading = false;
    });
  }

  TextEditingController _controllerFor(Block block) {
    return _controllers.putIfAbsent(
      block.id,
      () => TextEditingController(text: block.text),
    );
  }

  void _updateBlock(String id, Block Function(Block) update) {
    final index = _blocks.indexWhere((b) => b.id == id);
    if (index == -1) return;
    setState(() => _blocks[index] = update(_blocks[index]));
  }

  Future<void> _save() async {
    if (_loading || _saving) return;
    setState(() => _saving = true);

    final saved = await Services.items.save(
      item: _item.copyWith(title: _title.text.trim()),
      blocks: _blocks,
    );

    // بعد از ذخیره، شناسهٔ تسک‌های تازه در بلوک‌ها نوشته شده است.
    final blocks = await Services.items.blocksOf(_item.id);
    final tasks = await Services.tasks.byItem(_item.id);

    if (!mounted) return;
    setState(() {
      _item = saved;
      _blocks
        ..clear()
        ..addAll(blocks);
      _tasks.clear();
      for (final task in tasks) {
        if (task.blockId != null) _tasks[task.blockId!] = task;
      }
      _saving = false;
    });

    // هر تسکی که ساعت یادآور دارد، آلارم محلی می‌گیرد.
    for (final task in tasks) {
      if (task.remindAt != null && !task.done) {
        await Services.notifications.scheduleTask(task);
      }
    }
  }

  Future<void> _close() async {
    await _save();
    if (mounted) Navigator.of(context).pop();
  }

  Block _newBlock(BlockKind kind, {Map<String, dynamic> data = const {}}) {
    final now = DateTime.now();
    return Block(
      id: newId(),
      itemId: _item.id,
      kind: kind,
      position: _blocks.length,
      data: data,
      createdAt: now,
      updatedAt: now,
    );
  }

  void _addBlock(BlockKind kind) {
    setState(() {
      if (kind == BlockKind.sheet) {
        _blocks.add(
          _newBlock(
            kind,
            data: {
              'rows': [
                ['', '', ''],
                ['', '', ''],
                ['', '', ''],
              ],
              'selectedColumn': 0,
            },
          ),
        );
      } else if (kind == BlockKind.sketch) {
        _blocks.add(_newBlock(kind, data: {'strokes': <List<double>>[]}));
      } else {
        _blocks.add(_newBlock(kind));
      }
    });
  }

  Future<void> _addFileBlock() async {
    final result = await FilePicker.platform.pickFiles();
    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;
    if (file.path == null) return;

    final record = await Services.files.addFile(
      sourcePath: file.path!,
      originalName: file.name,
      itemId: _item.id,
    );

    if (!mounted) return;
    setState(() {
      _blocks.add(
        _newBlock(
          BlockKind.file,
          data: {
            'fileId': record.id,
            'name': record.originalName,
            'ext': record.ext,
            'size': record.size,
          },
        ),
      );
    });

    await _save();
  }

  Future<void> _addVoiceBlock() async {
    final result = await showModalBottomSheet<
      ({String path, int durationMs})
    >(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _VoiceRecordSheet(),
    );
    if (result == null) return;

    setState(() {
      _blocks.add(
        _newBlock(
          BlockKind.voice,
          data: {'path': result.path, 'durationMs': result.durationMs},
        ),
      );
    });
    await _save();
  }

  Future<void> _pickDue(Block block) async {
    final current = DualDate.fromMs(block.data['dueAt'] as int?);
    final now = DateTime.now();

    final date = await showDatePicker(
      context: context,
      initialDate: current ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
      helpText: 'تاریخ یادآور',
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current ?? now),
      helpText: 'ساعت یادآور',
    );
    if (!mounted) return;

    final due = DateTime(
      date.year,
      date.month,
      date.day,
      time?.hour ?? 9,
      time?.minute ?? 0,
    );

    final existing = _tasks[block.id];
    if (existing != null) {
      await Services.tasks.reschedule(existing.id, due, remindAt: due);
      final updated = await Services.tasks.byId(existing.id);
      if (updated != null && mounted) {
        setState(() => _tasks[block.id] = updated);
      }
    }

    _updateBlock(
      block.id,
      (b) => b.copyWith(
        data: {...b.data, 'dueAt': DualDate.toMs(due), 'remindAt': DualDate.toMs(due)},
      ),
    );
  }

  Future<void> _toggleTask(Block block) async {
    var task = _tasks[block.id];
    if (task == null) {
      // تسک هنوز در دیتابیس نیست؛ اول ذخیره تا ساخته شود.
      await _save();
      task = _tasks[block.id];
      if (task == null) return;
    }
    await Services.tasks.toggle(task.id);
    final updated = await Services.tasks.byId(task.id);
    if (updated != null && mounted) {
      setState(() => _tasks[block.id] = updated);
    }
  }

  void _deleteBlock(Block block) {
    setState(() => _blocks.removeWhere((b) => b.id == block.id));
    _controllers.remove(block.id)?.dispose();
  }

  Future<void> _togglePin() async {
    setState(() => _pinned = !_pinned);
    await Services.items.setPinned(_item.id, _pinned);
  }

  Future<void> _showMenu() async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.drive_file_move_outline),
              title: const Text('انتقال به پروژه'),
              onTap: () async {
                Navigator.pop(sheetContext);
                await _moveToProject();
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('انتقال به سطل بازیافت'),
              onTap: () async {
                Navigator.pop(sheetContext);
                await Services.items.softDelete(_item.id);
                if (mounted) Navigator.of(context).pop();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _moveToProject() async {
    final projects = await Services.projects.all();
    if (!mounted) return;
    final selected = await showModalBottomSheet<String?>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              title: const Text('بدون پروژه'),
              onTap: () => Navigator.pop(sheetContext, ''),
            ),
            for (final project in projects)
              ListTile(
                title: Text(project.name),
                onTap: () => Navigator.pop(sheetContext, project.id),
              ),
          ],
        ),
      ),
    );
    if (selected == null) return;
    await Services.items.moveToProject(
      _item.id,
      selected.isEmpty ? null : selected,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (didPop) return;
        await _close();
      },
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: Text(
            _saving ? 'در حال ذخیره…' : 'سند',
            style: const TextStyle(fontSize: 14),
          ),
          actions: [
            IconButton(
              tooltip: 'سنجاق',
              onPressed: _togglePin,
              icon: Icon(
                _pinned ? Icons.push_pin : Icons.push_pin_outlined,
                color: _pinned ? const Color(0xFFB08A3E) : null,
              ),
            ),
            IconButton(
              tooltip: 'بیشتر',
              onPressed: _showMenu,
              icon: const Icon(Icons.more_vert),
            ),
            const SizedBox(width: 4),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 6),
                    child: TextField(
                      controller: _title,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        height: 1.5,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'عنوان سند',
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.only(bottom: 24),
                      children: [
                        for (final block in _blocks)
                          Dismissible(
                            key: ValueKey(block.id),
                            direction: DismissDirection.endToStart,
                            onDismissed: (_) => _deleteBlock(block),
                            background: Container(
                              alignment: Alignment.centerLeft,
                              padding: const EdgeInsets.only(left: 24),
                              color: Colors.red.withOpacity(0.08),
                              child: const Icon(Icons.delete_outline),
                            ),
                            child: BlockEditorTile(
                              block: block,
                              controller:
                                  block.kind == BlockKind.text ||
                                      block.kind == BlockKind.task
                                  ? _controllerFor(block)
                                  : null,
                              task: _tasks[block.id],
                              onTextChanged: (value) => _updateBlock(
                                block.id,
                                (b) => b.copyWith(text: value),
                              ),
                              onToggleTask: () => _toggleTask(block),
                              onPickDue: block.kind == BlockKind.task
                                  ? () => _pickDue(block)
                                  : null,
                              onDataChanged: (data) => _updateBlock(
                                block.id,
                                (b) => b.copyWith(data: data),
                              ),
                              onDelete: () => _deleteBlock(block),
                            ),
                          ),
                        if (_blocks.isEmpty)
                          const EmptyHint(
                            icon: Icons.article_outlined,
                            text: 'سند خالی است. از نوار پایین یک بلوک اضافه کنید.',
                          ),
                      ],
                    ),
                  ),
                  _toolbar(),
                ],
              ),
      ),
    );
  }

  Widget _toolbar() {
    final tools = <({IconData icon, String label, VoidCallback onTap})>[
      (
        icon: Icons.notes,
        label: 'متن',
        onTap: () => _addBlock(BlockKind.text),
      ),
      (
        icon: Icons.check_box_outlined,
        label: 'تسک',
        onTap: () => _addBlock(BlockKind.task),
      ),
      (
        icon: Icons.attach_file,
        label: 'فایل',
        onTap: _addFileBlock,
      ),
      (
        icon: Icons.grid_on,
        label: 'شیت',
        onTap: () => _addBlock(BlockKind.sheet),
      ),
      (
        icon: Icons.mic_none,
        label: 'ویس',
        onTap: _addVoiceBlock,
      ),
      (
        icon: Icons.gesture,
        label: 'طرح',
        onTap: () => _addBlock(BlockKind.sketch),
      ),
    ];

    return SafeArea(
      top: false,
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFEDEBE5))),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            for (final tool in tools)
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: tool.onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(tool.icon, size: 20),
                      const SizedBox(height: 3),
                      Text(tool.label, style: const TextStyle(fontSize: 10.5)),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// ضبط صوتی در قالب شیت: شروع خودکار، توقف با دکمه.
class _VoiceRecordSheet extends StatefulWidget {
  const _VoiceRecordSheet();

  @override
  State<_VoiceRecordSheet> createState() => _VoiceRecordSheetState();
}

class _VoiceRecordSheetState extends State<_VoiceRecordSheet> {
  Timer? _timer;
  int _seconds = 0;
  bool _started = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final path = await Services.voice.start();
    if (!mounted) return;
    if (path == null) {
      setState(() => _failed = true);
      return;
    }
    setState(() => _started = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _seconds++);
    });
  }

  Future<void> _stop() async {
    _timer?.cancel();
    final result = await Services.voice.stop();
    if (!mounted) return;
    if (result.path == null) {
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).pop((
      path: result.path!,
      durationMs: result.durationMs,
    ));
  }

  Future<void> _cancel() async {
    _timer?.cancel();
    await Services.voice.cancel();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFFBFAF7),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 4,
            margin: const EdgeInsets.only(bottom: 18),
            decoration: BoxDecoration(
              color: const Color(0xFFDCD8CE),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          if (_failed)
            const Text(
              'دسترسی به میکروفون داده نشد. از تنظیمات برنامه اجازه بدهید.',
              textAlign: TextAlign.center,
            )
          else ...[
            const Icon(Icons.graphic_eq, size: 30),
            const SizedBox(height: 8),
            Text(
              DualDate.persianDigits(
                '${(_seconds ~/ 60).toString().padLeft(2, '0')}:${(_seconds % 60).toString().padLeft(2, '0')}',
              ),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              _started ? 'در حال ضبط…' : 'آماده‌سازی میکروفون…',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton(onPressed: _cancel, child: const Text('انصراف')),
                const SizedBox(width: 16),
                FilledButton.icon(
                  onPressed: _started ? _stop : null,
                  icon: const Icon(Icons.stop, size: 18),
                  label: const Text('پایان و درج'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
