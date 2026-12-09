import 'package:shamsi_date/shamsi_date.dart';

/// ابزار تاریخ دوگانه (شمسی + میلادی).
///
/// برای اینکه به فرمترهای کتابخانه وابسته نباشیم، نام ماه‌ها و روزها اینجا
/// تعریف شده‌اند و از shamsi_date فقط تبدیل و محاسبات استفاده می‌شود.
class DualDate {
  DualDate._();

  static const jalaliMonths = <String>[
    'فروردین',
    'اردیبهشت',
    'خرداد',
    'تیر',
    'مرداد',
    'شهریور',
    'مهر',
    'آبان',
    'آذر',
    'دی',
    'بهمن',
    'اسفند',
  ];

  static const weekdays = <String>[
    'شنبه',
    'یک‌شنبه',
    'دوشنبه',
    'سه‌شنبه',
    'چهارشنبه',
    'پنج‌شنبه',
    'جمعه',
  ];

  static const gregorianMonths = <String>[
    'ژانویه',
    'فوریه',
    'مارس',
    'آوریل',
    'مه',
    'ژوئن',
    'ژوئیه',
    'اوت',
    'سپتامبر',
    'اکتبر',
    'نوامبر',
    'دسامبر',
  ];

  static const persianWeekdayShort = <String>[
    'ش',
    'ی',
    'د',
    'س',
    'چ',
    'پ',
    'ج',
  ];

  static String persianDigits(String input) {
    const latin = '0123456789';
    const persian = '۰۱۲۳۴۵۶۷۸۹';
    final sb = StringBuffer();
    for (final ch in input.split('')) {
      final i = latin.indexOf(ch);
      sb.write(i == -1 ? ch : persian[i]);
    }
    return sb.toString();
  }

  static Jalali jalali(DateTime d) => Jalali.fromDateTime(d);

  /// شاخص ستون در تقویم هفت‌ستونهٔ ایرانی (شنبه = ۰).
  static int weekdayColumn(DateTime d) => (d.weekday + 1) % 7;

  static String weekdayName(DateTime d) => weekdays[weekdayColumn(d)];

  static String jalaliShort(DateTime d) {
    final j = jalali(d);
    return persianDigits('${j.day} ${jalaliMonths[j.month - 1]} ${j.year}');
  }

  static String jalaliLong(DateTime d) =>
      '${weekdayName(d)} ${jalaliShort(d)}';

  /// تاریخ میلادی کوتاه، مثل «۹ دسامبر ۲۰۲۶».
  static String gregorianShort(DateTime d) => persianDigits(
    '${d.day} ${gregorianMonths[d.month - 1]} ${d.year}',
  );

  static String gregorianLong(DateTime d) {
    final j = jalali(d);
    final gregorian = '${d.day} ${gregorianMonths[d.month - 1]} ${d.year}';
    // سال میلادی را از خود تاریخ می‌گیریم نه از سال شمسی.
    return '$gregorian (${persianDigits(j.year.toString())} ش)';
  }

  static String clock(DateTime d) => persianDigits(
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}',
  );

  static bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static bool isToday(DateTime d) => sameDay(d, DateTime.now());

  static bool isTomorrow(DateTime d) =>
      sameDay(d, DateTime.now().add(const Duration(days: 1)));

  static String relative(DateTime d) {
    final now = DateTime.now();
    if (sameDay(d, now)) return 'امروز';
    if (sameDay(d, now.add(const Duration(days: 1)))) return 'فردا';
    if (sameDay(d, now.subtract(const Duration(days: 1)))) return 'دیروز';
    final diff = d.difference(now).inDays;
    if (diff < 0) return '${persianDigits((-diff).toString())} روز گذشته';
    if (diff < 30) return '${persianDigits(diff.toString())} روز آینده';
    return jalaliShort(d);
  }

  static String dueLabel(DateTime? due) {
    if (due == null) return 'بدون تاریخ';
    if (sameDay(due, DateTime.now())) return 'امروز ${clock(due)}'.trim();
    return '${relative(due)} ${clock(due)}'.trim();
  }

  static int jalaliMonthLength(int year, int month) {
    try {
      return Jalali(year, month, 1).monthLength;
    } catch (_) {
      return month <= 6 ? 31 : (month <= 11 ? 30 : 29);
    }
  }

  static DateTime jalaliToDate(int year, int month, int day) =>
      Jalali(year, month, day).toDateTime();

  /// اول ماه شمسی به‌صورت DateTime (برای ساخت شبکهٔ تقویم).
  static DateTime firstDayOfJalaliMonth(int year, int month) =>
      jalaliToDate(year, month, 1);

  static DateTime startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

  static DateTime endOfDay(DateTime d) =>
      DateTime(d.year, d.month, d.day, 23, 59, 59, 999);

  /// ذخیره‌سازی تاریخ‌ها به‌صورت millisecond.
  static int toMs(DateTime d) => d.millisecondsSinceEpoch;

  static DateTime? fromMs(int? ms) =>
      ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);

  /// «ساعت ۱۴» یا «۱۴:۳۰» را به یک DateTime در همان روز تبدیل می‌کند.
  static DateTime? timeOfDayOn(DateTime day, String text) {
    final normalized = persianDigits(text);
    final match = RegExp(r'(\d{1,2})(?::(\d{1,2}))?').firstMatch(normalized);
    if (match == null) return null;
    final hour = int.tryParse(match.group(1) ?? '');
    if (hour == null || hour > 23) return null;
    final minute = int.tryParse(match.group(2) ?? '0') ?? 0;
    return DateTime(day.year, day.month, day.day, hour, minute);
  }
}
