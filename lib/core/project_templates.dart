/// قالب‌های آمادهٔ پروژه.
///
/// هر قالب فقط چند سند آغازین با بلوک‌های ساده می‌سازد؛ هیچ فایل یا تسک
/// بیرونی لازم نیست. `kind` نام `BlockKind` است تا این فایل به لایهٔ داده
/// وابسته نشود.
class TemplateBlock {
  const TemplateBlock({required this.kind, this.text = ''});

  final String kind;
  final String text;
}

class TemplateItem {
  const TemplateItem({required this.title, required this.blocks});

  final String title;
  final List<TemplateBlock> blocks;
}

class ProjectTemplate {
  const ProjectTemplate({
    required this.name,
    required this.description,
    required this.icon,
    required this.items,
  });

  final String name;
  final String description;

  /// کلید آیکن؛ در رابط کاربری به آیکن تبدیل می‌شود.
  final String icon;
  final List<TemplateItem> items;
}

const List<ProjectTemplate> projectTemplates = [
  ProjectTemplate(
    name: 'پروژهٔ خالی',
    description: 'بدون سند آماده',
    icon: 'blank',
    items: [],
  ),
  ProjectTemplate(
    name: 'پروژهٔ کاری',
    description: 'خلاصه، کارها و یادداشت‌ها',
    icon: 'work',
    items: [
      TemplateItem(
        title: 'خلاصهٔ پروژه',
        blocks: [
          TemplateBlock(kind: 'text', text: 'هدف پروژه'),
          TemplateBlock(kind: 'text', text: 'محدودهٔ کار'),
          TemplateBlock(kind: 'text', text: 'ریسک‌ها'),
        ],
      ),
      TemplateItem(
        title: 'کارها',
        blocks: [
          TemplateBlock(kind: 'task', text: 'تعیین هدف'),
          TemplateBlock(kind: 'task', text: 'برنامهٔ زمان‌بندی'),
          TemplateBlock(kind: 'task', text: 'بازبینی نهایی'),
        ],
      ),
    ],
  ),
  ProjectTemplate(
    name: 'جلسه',
    description: 'دستور جلسه و پیگیری',
    icon: 'meeting',
    items: [
      TemplateItem(
        title: 'صورت‌جلسه',
        blocks: [
          TemplateBlock(kind: 'text', text: 'تاریخ و حاضران'),
          TemplateBlock(kind: 'text', text: 'دستور جلسه'),
          TemplateBlock(kind: 'text', text: 'تصمیم‌ها'),
        ],
      ),
      TemplateItem(
        title: 'پیگیری‌ها',
        blocks: [
          TemplateBlock(kind: 'task', text: 'ارسال صورت‌جلسه'),
          TemplateBlock(kind: 'task', text: 'انجام کارهای توافقی'),
        ],
      ),
    ],
  ),
  ProjectTemplate(
    name: 'روزنوشت',
    description: 'یادداشت روزانه',
    icon: 'journal',
    items: [
      TemplateItem(
        title: 'امروز',
        blocks: [
          TemplateBlock(kind: 'text', text: 'چه کاری خوب پیش رفت؟'),
          TemplateBlock(kind: 'text', text: 'چه چیزی مانع بود؟'),
          TemplateBlock(kind: 'text', text: 'کار فردا'),
        ],
      ),
    ],
  ),
];
