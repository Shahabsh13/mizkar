import 'package:flutter/material.dart';

import '../../core/app_events.dart';
import '../../core/dates.dart';
import '../../core/services.dart';
import '../../data/models/item.dart';
import '../../data/models/project.dart';
import '../widgets/common.dart';
import 'item_editor_screen.dart';

/// تب پروژه‌ها: فضاهای موضوعی و آیتم‌های بی‌پروژه.
class ProjectsScreen extends StatelessWidget {
  const ProjectsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ValueListenableBuilder<int>(
        valueListenable: AppEvents.revision,
        builder: (context, _, __) {
          return RefreshIndicator(
            onRefresh: () async => AppEvents.bump(),
            child: ListView(
              padding: const EdgeInsets.only(bottom: 100),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
                  child: Row(
                    children: [
                      Text(
                        'پروژه‌ها و فضاها',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'پروژهٔ جدید',
                        onPressed: () => _createProject(context),
                        icon: const Icon(Icons.create_new_folder_outlined),
                      ),
                    ],
                  ),
                ),
                const _ProjectList(),
                const SectionHeader(
                  title: 'بدون پروژه',
                  icon: Icons.inbox_outlined,
                ),
                const _LooseItems(),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _createProject(BuildContext context) async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('پروژهٔ جدید'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'نام پروژه'),
          onSubmitted: (value) => Navigator.pop(dialogContext, value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: const Text('ساخت'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.trim().isEmpty) return;
    await Services.projects.create(name);
  }
}

class _ProjectList extends StatelessWidget {
  const _ProjectList();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Project>>(
      future: Services.projects.all(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final projects = snapshot.data!;
        if (projects.isEmpty) {
          return const EmptyHint(
            icon: Icons.folder_open_outlined,
            text: 'هنوز پروژه‌ای نساخته‌اید. با آیکن پوشه در بالا شروع کنید.',
          );
        }
        return Column(
          children: [
            for (final project in projects)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ProjectDetailScreen(project: project),
                    ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFEDEBE5)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: Color(project.color).withOpacity(0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.folder_rounded,
                            color: Color(project.color),
                            size: 21,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                project.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14.5,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${DualDate.persianDigits('${project.itemCount}')} مورد',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          iconSize: 18,
                          onPressed: () => _confirmDelete(context, project),
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Future<void> _confirmDelete(BuildContext context, Project project) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('حذف «${project.name}»؟'),
        content: const Text(
          'آیتم‌های داخل پروژه حذف نمی‌شوند و به «بدون پروژه» منتقل می‌شوند.',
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
    await Services.projects.delete(project.id);
  }
}

class _LooseItems extends StatelessWidget {
  const _LooseItems();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Item>>(
      future: Services.items.withoutProject(),
      builder: (context, snapshot) {
        final items = snapshot.data ?? const <Item>[];
        if (items.isEmpty) {
          return const EmptyHint(
            icon: Icons.inbox_outlined,
            text: 'همهٔ اسناد در پروژه‌ها دسته‌بندی شده‌اند.',
          );
        }
        return Column(
          children: [
            for (final item in items)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 3),
                child: ItemCard(
                  item: item,
                  onTap: () => openItemEditor(context, item),
                ),
              ),
          ],
        );
      },
    );
  }
}

class ProjectDetailScreen extends StatelessWidget {
  const ProjectDetailScreen({super.key, required this.project});

  final Project project;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(project.name)),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final item = await Services.items.create(projectId: project.id);
          if (!context.mounted) return;
          await openItemEditor(context, item);
        },
        child: const Icon(Icons.add),
      ),
      body: ValueListenableBuilder<int>(
        valueListenable: AppEvents.revision,
        builder: (context, _, __) {
          return FutureBuilder<List<Item>>(
            future: Services.items.byProject(project.id),
            builder: (context, snapshot) {
              final items = snapshot.data ?? const <Item>[];
              if (items.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Text('این پروژه هنوز سندی ندارد.'),
                  ),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(20),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final item = items[index];
                  return ItemCard(
                    item: item,
                    onTap: () => openItemEditor(context, item),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
