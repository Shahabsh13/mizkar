import '../../core/dates.dart';
import '../../core/text_normalizer.dart';

enum AssistantIntentType {
  search,
  addTask,
  completeTask,
  openItem,
  openProject,
  today,
  pinned,
  help,
  unknown,
}

class AssistantIntent {
  const AssistantIntent({
    required this.type,
    required this.raw,
    this.query = '',
    this.when,
  });

  final AssistantIntentType type;
  final String raw;

  /// موضوع دستور با کلمات دستوری حذف‌شده.
  final String query;

  /// تاریخ/ساعت استخراج‌شده (برای ساخت تسک).
  final DateTime? when;
}

/// تشخیص قصد کاربر بدون هیچ مدل زبانی: فقط الگو و کلیدواژه.
///
/// این موتور سبک و آفلاین است و برای دستورهای تکراری روزمره طراحی شده،
/// نه برای گفت‌وگوی آزاد. همه‌چیز روی متن نرمال‌شده کار می‌کند تا نیم‌فاصله و
/// «ي/ك» عربی هم دستور را نشکند.
class IntentParser {
  static const _completeKeywords = [
    'انجام شد',
    'تمام شد',
    'تیک بزن',
    'تیک',
    'انجام دادم',
    'چک کن',
    'بسته شد',
  ];

  static const _addTaskKeywords = [
    'یادم بنداز',
    'تسک',
    'کار جدید',
    'اضافه کن',
    'ثبت کن',
    'باید',
  ];

  static const _searchKeywords = [
    'جستجو',
    'جست و جو',
    'پیدا کن',
    'پیدا',
    'بگرد',
    'سرچ',
    'نشان بده',
    'کجاست',
    'دنبال',
    'فایل',
  ];

  static const _todayKeywords = ['امروز', 'برنامه امروز', 'کارهای امروز'];
  static const _pinnedKeywords = ['سنجاق', 'پین'];
  static const _helpKeywords = ['کمک', 'راهنما', 'چه کاری'];
  static const _openKeywords = ['باز کن', 'برو به', 'باز'];

  static const _weekdays = <String, int>{
    'شنبه': 0,
    'یکشنبه': 1,
    'یک شنبه': 1,
    'دوشنبه': 2,
    'دو شنبه': 2,
    'سه شنبه': 3,
    'سهشنبه': 3,
    'چهارشنبه': 4,
    'چهار شنبه': 4,
    'پنجشنبه': 5,
    'پنج شنبه': 5,
    'جمعه': 6,
  };

  static AssistantIntent parse(String input) {
    final normalized = normalizeFa(input);
    if (normalized.isEmpty) {
      return AssistantIntent(type: AssistantIntentType.unknown, raw: input);
    }

    final when = extractDate(normalized);

    String strip(String text, List<String> keywords) {
      var result = text;
      for (final keyword in keywords) {
        result = result.replaceAll(keyword, ' ');
      }
      return result.replaceAll(RegExp(r'\s+'), ' ').trim();
    }

    bool has(List<String> keywords) =>
        keywords.any((keyword) => normalized.contains(keyword));

    if (has(_helpKeywords) && normalized.length <= 20) {
      return AssistantIntent(type: AssistantIntentType.help, raw: input);
    }

    if (has(_completeKeywords)) {
      return AssistantIntent(
        type: AssistantIntentType.completeTask,
        raw: input,
        query: _cleanQuery(strip(normalized, _completeKeywords)),
      );
    }

    if (has(_addTaskKeywords) && !normalized.startsWith('جستجو')) {
      final query = _cleanQuery(
        strip(normalized, [..._addTaskKeywords, ..._dateWords]),
      );
      return AssistantIntent(
        type: query.isEmpty
            ? AssistantIntentType.unknown
            : AssistantIntentType.addTask,
        raw: input,
        query: query,
        when: when,
      );
    }

    if (has(_todayKeywords) && normalized.length <= 24) {
      return AssistantIntent(type: AssistantIntentType.today, raw: input);
    }

    if (has(_pinnedKeywords) && normalized.length <= 24) {
      return AssistantIntent(type: AssistantIntentType.pinned, raw: input);
    }

    if (has(_openKeywords) && normalized.length <= 40) {
      final query = _cleanQuery(strip(normalized, _openKeywords));
      if (query.isNotEmpty) {
        return AssistantIntent(
          type: AssistantIntentType.openItem,
          raw: input,
          query: query,
        );
      }
    }

    if (has(_searchKeywords)) {
      final query = _cleanQuery(
        strip(normalized, [..._searchKeywords, ..._dateWords]),
      );
      return AssistantIntent(
        type: query.isEmpty
            ? AssistantIntentType.unknown
            : AssistantIntentType.search,
        raw: input,
        query: query,
      );
    }

    // اگر هیچ الگویی نخورد، خودِ متن را جستجو می‌کنیم؛ این بهتر از «نفهمیدم» است.
    return AssistantIntent(
      type: AssistantIntentType.search,
      raw: input,
      query: normalized,
    );
  }

  static const _dateWords = [
    'امروز',
    'فردا',
    'پس فردا',
    'دیروز',
    ..._weekdayKeys,
    'ساعت',
  ];

  static const _weekdayKeys = [
    'شنبه',
    'یکشنبه',
    'یک شنبه',
    'دوشنبه',
    'دو شنبه',
    'سه شنبه',
    'چهارشنبه',
    'چهار شنبه',
    'پنجشنبه',
    'پنج شنبه',
    'جمعه',
  ];

  /// استخراج تاریخ از عبارت‌هایی مثل «فردا ساعت ۱۰» یا «سه‌شنبه».
  static DateTime? extractDate(String normalized) {
    final now = DateTime.now();
    DateTime day = DateTime(now.year, now.month, now.day);

    var hasDay = false;
    if (normalized.contains('پس فردا')) {
      day = day.add(const Duration(days: 2));
      hasDay = true;
    } else if (normalized.contains('فردا')) {
      day = day.add(const Duration(days: 1));
      hasDay = true;
    } else if (normalized.contains('امروز')) {
      hasDay = true;
    } else {
      for (final entry in _weekdays.entries) {
        if (normalized.contains(entry.key)) {
          final currentColumn = DualDate.weekdayColumn(now);
          var delta = (entry.value - currentColumn + 7) % 7;
          if (delta == 0) delta = 7;
          day = day.add(Duration(days: delta));
          hasDay = true;
          break;
        }
      }
    }

    final time = DualDate.timeOfDayOn(day, normalized);
    if (time == null) {
      return hasDay ? day : null;
    }
    return time;
  }

  static String _cleanQuery(String value) {
    return value
        // عبارت زمان را از متن کار حذف می‌کند: «ساعت ۱۰» و «۱۰:۳۰»
        .replaceAll(RegExp(r'ساعت\s*\d{1,2}(:\d{1,2})?'), ' ')
        .replaceAll(RegExp(r'\d{1,2}:\d{1,2}'), ' ')
        .replaceAll(RegExp(r'\b(ساعت|رو|را|برای|به)\b'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}
