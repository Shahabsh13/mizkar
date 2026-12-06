import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';

import '../../core/app_events.dart';
import '../../core/dates.dart';
import '../../core/services.dart';
import '../../core/utils.dart';
import '../../data/models/file_record.dart';
import '../widgets/common.dart';
import 'file_preview_sheet.dart';

/// تب کتابخانه: نمایهٔ خودکار همهٔ فایل‌ها با فیلتر فرمت.
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String _filter = 'همه';

  static const _filters = <String, String>{
    'همه': 'all',
    'PDF': 'pdf',
    'اکسل': 'excel',
    'ورد': 'word',
    'عکس': 'image',
    'صوت': 'audio',
    'سایر': 'other',
  };

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ValueListenableBuilder<int>(
        valueListenable: AppEvents.revision,
        builder: (context, _, __) {
          return FutureBuilder<List<FileRecord>>(
            future: Services.files.all(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final all = snapshot.data!;
              final group = _filters[_filter]!;
              final files = group == 'all'
                  ? all
                  : all.where((f) => extGroupOf(f.ext) == group).toList();

              return RefreshIndicator(
                onRefresh: () async => AppEvents.bump(),
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                        child: Row(
                          children: [
                            Text(
                              'کتابخانه',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            const Spacer(),
                            IconButton(
                              tooltip: 'افزودن فایل',
                              onPressed: _importFile,
                              icon: const Icon(Icons.upload_file_outlined),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: 46,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          children: [
                            for (final entry in _filters.entries)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                ),
                                child: ChoiceChip(
                                  label: Text(entry.key),
                                  selected: _filter == entry.key,
                                  onSelected: (_) =>
                                      setState(() => _filter = entry.key),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    if (files.isEmpty)
                      const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.only(top: 28),
                          child: EmptyHint(
                            icon: Icons.folder_copy_outlined,
                            text: 'فایلی در این دسته نیست. با آیکن بالا فایل اضافه کنید یا از Share Sheet گوشی استفاده کنید.',
                          ),
                        ),
                      )
                    else
                      SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) =>
                              _fileTile(context, files[index]),
                          childCount: files.length,
                        ),
                      ),
                    const SliverToBoxAdapter(child: SizedBox(height: 100)),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _fileTile(BuildContext context, FileRecord record) {
    final group = extGroupOf(record.ext);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => FilePreviewSheet.show(context, record),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFEDEBE5)),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _colorFor(group).withOpacity(0.14),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(_iconFor(group), size: 19, color: _colorFor(group)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.originalName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        formatBytes(record.size),
                        DualDate.persianDigits(
                          '${record.createdAt.year}-${record.createdAt.month}',
                        ),
                        if (record.ownerTitle != null &&
                            record.ownerTitle!.isNotEmpty)
                          'در: ${record.ownerTitle}',
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              IconButton(
                iconSize: 18,
                onPressed: () => _confirmDelete(context, record),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, FileRecord record) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('حذف فایل؟'),
        content: Text(
          '«${record.originalName}» از حافظهٔ برنامه حذف می‌شود. این کار '
          'قابل بازگشت نیست.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await Services.files.delete(record.id);
  }

  Future<void> _importFile() async {
    final result = await FilePicker.platform.pickFiles();
    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;
    if (file.path == null) return;

    await Services.files.addFile(
      sourcePath: file.path!,
      originalName: file.name,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('«${file.name}» به کتابخانه اضافه شد')),
    );
  }

  IconData _iconFor(String group) {
    switch (group) {
      case 'pdf':
        return Icons.picture_as_pdf_outlined;
      case 'excel':
        return Icons.table_chart_outlined;
      case 'word':
        return Icons.article_outlined;
      case 'image':
        return Icons.image_outlined;
      case 'audio':
        return Icons.audiotrack_outlined;
      case 'video':
        return Icons.videocam_outlined;
      default:
        return Icons.insert_drive_file_outlined;
    }
  }

  Color _colorFor(String group) {
    switch (group) {
      case 'pdf':
        return const Color(0xFFEB5757);
      case 'excel':
        return const Color(0xFF00A884);
      case 'word':
        return const Color(0xFF2D9CDB);
      case 'image':
        return const Color(0xFF9B51E0);
      case 'audio':
        return const Color(0xFFF2994A);
      default:
        return const Color(0xFF8A8F9C);
    }
  }
}
