import '../core/project_templates.dart';
import '../core/utils.dart';
import '../data/models/block.dart';
import '../data/repositories/item_repository.dart';

/// ساخت سندهای آغازین یک پروژه از قالب.
class ProjectTemplateService {
  final ItemRepository _items = ItemRepository();

  /// تعداد سندهای ساخته‌شده را برمی‌گرداند.
  Future<int> apply(ProjectTemplate template, String projectId) async {
    if (template.items.isEmpty) return 0;

    var created = 0;
    for (final seed in template.items) {
      final item = await _items.create(
        projectId: projectId,
        title: seed.title,
      );
      final now = DateTime.now();
      final blocks = <Block>[
        for (var i = 0; i < seed.blocks.length; i++)
          Block(
            id: newId(),
            itemId: item.id,
            kind: _kindOf(seed.blocks[i].kind),
            position: i,
            text: seed.blocks[i].text,
            createdAt: now,
            updatedAt: now,
          ),
      ];
      await _items.save(item: item, blocks: blocks);
      created++;
    }
    return created;
  }

  BlockKind _kindOf(String name) => BlockKind.values.firstWhere(
    (kind) => kind.name == name,
    orElse: () => BlockKind.text,
  );
}
