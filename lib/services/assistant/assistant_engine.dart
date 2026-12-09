import '../../core/dates.dart';
import '../../data/models/item.dart';
import '../../data/models/task.dart';
import '../../data/repositories/item_repository.dart';
import '../../data/repositories/search_repository.dart';
import '../../data/repositories/task_repository.dart';
import '../notification_service.dart';
import 'intent_parser.dart';

enum AssistantCardKind { item, file, task, action }

class AssistantCard {
  const AssistantCard({
    required this.id,
    required this.title,
    this.subtitle = '',
    this.kind = AssistantCardKind.item,
  });

  final String id;
  final String title;
  final String subtitle;
  final AssistantCardKind kind;
}

/// پاسخ دستیار: چند خط متن کوتاه + کارت‌های قابل لمس.
class AssistantResponse {
  const AssistantResponse({
    required this.message,
    this.cards = const [],
    this.openItemId,
    this.openProjectId,
    this.showToday = false,
    this.showPinned = false,
  });

  final String message;
  final List<AssistantCard> cards;

  /// اگر پر باشد، رابط کاربری باید آن آیتم را باز کند.
  final String? openItemId;
  final String? openProjectId;
  final bool showToday;
  final bool showPinned;
}

class _PendingChoice {
  _PendingChoice({
    required this.kind,
    required this.candidates,
    required this.action,
  });

  final AssistantCardKind kind;
  final List<AssistantCard> candidates;
  final String action;
}

/// موتور فرامین آفلاین.
///
/// رفع ابهام: وقتی چند نتیجهٔ مشابه هست، شماره‌دار نشان می‌دهد و منتظر
/// انتخاب می‌ماند؛ تا انتخاب کاربر هیچ اقدامی انجام نمی‌شود.
class AssistantEngine {
  final ItemRepository _items = ItemRepository();
  final TaskRepository _tasks = TaskRepository();
  final SearchRepository _search = SearchRepository();
  final NotificationService _notifications = NotificationService();

  _PendingChoice? _pending;

  bool get isAwaitingChoice => _pending != null;

  void reset() => _pending = null;

  Future<AssistantResponse> handle(String input) async {
    final text = input.trim();
    if (text.isEmpty) {
      return const AssistantResponse(message: 'چه کاری برایتان انجام بدهم؟');
    }

    if (_pending != null) {
      final resolved = await _resolveChoice(text);
      if (resolved != null) return resolved;
    }

    final intent = IntentParser.parse(text);

    switch (intent.type) {
      case AssistantIntentType.help:
        return const AssistantResponse(
          message:
              'چند نمونه دستور: «فاکتور آبان را پیدا کن»، «تسک فردا ساعت ۱۰ '
              'تماس با دفتر»، «کار تماس با دفتر انجام شد»، «سنجاق‌شده‌ها»، '
              '«امروز چه کاری دارم»',
        );

      case AssistantIntentType.today:
        return const AssistantResponse(
          message: 'کارهای امروز را نشان می‌دهم.',
          showToday: true,
        );

      case AssistantIntentType.pinned:
        final pinned = await _items.pinned();
        if (pinned.isEmpty) {
          return const AssistantResponse(message: 'چیزی سنجاق نشده است.');
        }
        return AssistantResponse(
          message: '${pinned.length} مورد سنجاق‌شده دارید.',
          cards: pinned
              .map(
                (item) => AssistantCard(
                  id: item.id,
                  title: item.displayTitle,
                  subtitle: item.preview,
                ),
              )
              .toList(),
        );

      case AssistantIntentType.search:
        return _runSearch(intent.query);

      case AssistantIntentType.openItem:
        return _openByTitle(intent.query);

      case AssistantIntentType.openProject:
        return const AssistantResponse(
          message: 'پروژه‌ها را از تب پروژه‌ها باز کنید.',
        );

      case AssistantIntentType.addTask:
        return _addTask(intent.query, intent.when);

      case AssistantIntentType.completeTask:
        return _completeTask(intent.query);

      case AssistantIntentType.unknown:
        return const AssistantResponse(
          message:
              'دستور را نفهمیدم. می‌توانید اسم فایل را بگویید تا جستجو کنم، '
              'یا بنویسید «کمک».',
        );
    }
  }

  Future<AssistantResponse> _runSearch(String query) async {
    final hits = await _search.search(query, limit: 6);
    if (hits.isEmpty) {
      return AssistantResponse(
        message: 'چیزی برای «$query» پیدا نشد.',
      );
    }
    if (hits.length == 1) {
      final hit = hits.first;
      return AssistantResponse(
        message: hit.isFile ? 'یک فایل پیدا شد.' : 'یک یادداشت پیدا شد.',
        cards: [
          AssistantCard(
            id: hit.docId,
            title: hit.title.isEmpty ? 'بدون عنوان' : hit.title,
            subtitle: hit.snippet,
            kind: hit.isFile ? AssistantCardKind.file : AssistantCardKind.item,
          ),
        ],
        openItemId: hit.isFile ? null : hit.docId,
      );
    }
    return AssistantResponse(
      message: '${hits.length} نتیجه پیدا شد؛ کدام را باز کنم؟',
      cards: hits
          .map(
            (hit) => AssistantCard(
              id: hit.docId,
              title: hit.title.isEmpty ? 'بدون عنوان' : hit.title,
              subtitle: hit.snippet,
              kind: hit.isFile ? AssistantCardKind.file : AssistantCardKind.item,
            ),
          )
          .toList(),
    );
  }

  Future<AssistantResponse> _openByTitle(String query) async {
    final matches = await _items.searchByTitle(query);
    if (matches.isEmpty) {
      return AssistantResponse(message: 'موردی با عنوان «$query» نبود.');
    }
    if (matches.length == 1) {
      final item = matches.first;
      return AssistantResponse(
        message: '«${item.displayTitle}» را باز کردم.',
        openItemId: item.id,
      );
    }
    _pending = _PendingChoice(
      kind: AssistantCardKind.item,
      action: 'open',
      candidates: matches
          .map(
            (item) => AssistantCard(
              id: item.id,
              title: item.displayTitle,
              subtitle: item.preview,
            ),
          )
          .toList(),
    );
    return AssistantResponse(
      message: 'چند مورد با این عنوان هست؛ شماره را بگویید:',
      cards: _pending!.candidates,
    );
  }

  Future<AssistantResponse> _addTask(String query, DateTime? when) async {
    if (query.isEmpty) {
      return const AssistantResponse(
        message: 'متن کار را هم بگویید؛ مثلاً «تسک فردا ساعت ۱۰ تماس با دفتر».',
      );
    }
    final task = await _tasks.create(title: query, dueAt: when);
    if (when != null) {
      await _notifications.scheduleTask(task);
    }
    return AssistantResponse(
      message: when == null
          ? 'کار «$query» ثبت شد.'
          : 'کار «$query» برای ${DualDate.dueLabel(when)} ثبت شد.',
    );
  }

  Future<AssistantResponse> _completeTask(String query) async {
    if (query.isEmpty) {
      return const AssistantResponse(
        message: 'کدام کار انجام شد؟ عنوانش را بگویید.',
      );
    }
    final matches = await _tasks.findOpenByTitle(query);

    if (matches.isEmpty) {
      return AssistantResponse(message: 'کار بازی با «$query» پیدا نشد.');
    }
    if (matches.length == 1) {
      await _tasks.toggle(matches.first.id);
      await _notifications.cancelForTask(matches.first.id);
      return AssistantResponse(
        message: '«${matches.first.title}» انجام‌شده شد.',
      );
    }

    _pending = _PendingChoice(
      kind: AssistantCardKind.task,
      action: 'complete',
      candidates: matches
          .map(
            (task) => _taskCard(task),
          )
          .toList(),
    );
    return AssistantResponse(
      message: '${matches.length} کار مشابه هست؛ شماره را بگویید:',
      cards: _pending!.candidates,
    );
  }

  AssistantCard _taskCard(Task task) => AssistantCard(
    id: task.id,
    title: task.title,
    subtitle: DualDate.dueLabel(task.dueAt),
    kind: AssistantCardKind.task,
  );

  /// ورودی «۲» یا «۲ و ۳» را به انتخاب واقعی تبدیل می‌کند.
  Future<AssistantResponse?> _resolveChoice(String input) async {
    final pending = _pending;
    if (pending == null) return null;

    if (input.contains('لغو') || input.contains('بی خیال')) {
      _pending = null;
      return const AssistantResponse(message: 'لغو شد.');
    }

    final normalized = input
        .replaceAllMapped(RegExp(r'[۰-۹]'), (match) => '${match[0]!.codeUnitAt(0) - 0x06F0}')
        .replaceAllMapped(RegExp(r'[٠-٩]'), (match) => '${match[0]!.codeUnitAt(0) - 0x0660}');

    final numbers = RegExp(r'\d+')
        .allMatches(normalized)
        .map((m) => int.parse(m.group(0)!))
        .toList();

    if (numbers.isEmpty) {
      _pending = null;
      return null; // دستور جدید؛ ابهام لغو می‌شود.
    }

    final selected = <AssistantCard>[];
    for (final n in numbers) {
      if (n >= 1 && n <= pending.candidates.length) {
        selected.add(pending.candidates[n - 1]);
      }
    }
    if (selected.isEmpty) {
      return AssistantResponse(
        message: 'شمارهٔ معتبر بین ۱ تا ${pending.candidates.length} را بگویید.',
      );
    }

    _pending = null;

    if (pending.action == 'open') {
      final first = selected.first;
      return AssistantResponse(
        message: '«${first.title}» را باز کردم.',
        openItemId: first.id,
      );
    }

    if (pending.action == 'complete') {
      for (final card in selected) {
        await _tasks.toggle(card.id);
        await _notifications.cancelForTask(card.id);
      }
      return AssistantResponse(
        message: selected.length == 1
            ? '«${selected.first.title}» انجام‌شده شد.'
            : '${selected.length} کار انجام‌شده شد.',
      );
    }

    return null;
  }

  /// عنوان آیتم برای نمایش کارت، وقتی فقط شناسه داریم.
  Future<String> titleOfItem(String id) async {
    final item = await _items.byId(id);
    return item?.displayTitle ?? 'بدون عنوان';
  }

  static String typeLabel(ItemType type) {
    switch (type) {
      case ItemType.note:
        return 'یادداشت';
      case ItemType.link:
        return 'لینک';
      case ItemType.file:
        return 'فایل';
    }
  }
}
