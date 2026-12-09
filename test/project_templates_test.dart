import 'package:flutter_test/flutter_test.dart';
import 'package:myarchive/core/project_templates.dart';
import 'package:myarchive/data/models/block.dart';

void main() {
  test('همهٔ قالب‌ها نام دارند و یک قالب خالی هست', () {
    expect(projectTemplates, isNotEmpty);
    for (final template in projectTemplates) {
      expect(template.name.trim(), isNotEmpty);
    }
    expect(
      projectTemplates.any((template) => template.items.isEmpty),
      isTrue,
    );
  });

  test('نوع بلوک همهٔ قالب‌ها معتبر است', () {
    final names = BlockKind.values.map((kind) => kind.name).toSet();
    for (final template in projectTemplates) {
      for (final item in template.items) {
        expect(item.title.trim(), isNotEmpty);
        for (final block in item.blocks) {
          expect(names.contains(block.kind), isTrue, reason: block.kind);
        }
      }
    }
  });

  test('قالب کاری هم سند دارد هم کار', () {
    final work = projectTemplates.firstWhere((t) => t.icon == 'work');
    expect(work.items.length, greaterThan(1));
    final hasTask = work.items.any(
      (item) => item.blocks.any((block) => block.kind == 'task'),
    );
    expect(hasTask, isTrue);
  });
}
