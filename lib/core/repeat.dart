import 'dates.dart';

/// قاعدهٔ تکرار یک کار.
///
/// قاعده به‌صورت یک رشتهٔ کوتاه در ستون `repeat_rule` ذخیره می‌شود تا بعداً
/// بتوان قاعدهٔ تازه اضافه کرد، بدون مهاجرت دیتابیس.
class RepeatRule {
  RepeatRule._();

  static const String none = '';
  static const String daily = 'daily';
  static const String weekly = 'weekly';
  static const String monthly = 'monthly';
  static const String yearly = 'yearly';

  static const List<String> all = [none, daily, weekly, monthly, yearly];

  static String label(String rule) {
    switch (rule) {
      case daily:
        return 'هر روز';
      case weekly:
        return 'هر هفته';
      case monthly:
        return 'هر ماه';
      case yearly:
        return 'هر سال';
      default:
        return 'بدون تکرار';
    }
  }

  /// سررسید بعدی بعد از [due] (با حفظ ساعت و دقیقه).
  static DateTime next(DateTime due, String rule) {
    switch (rule) {
      case daily:
        return due.add(const Duration(days: 1));
      case weekly:
        return due.add(const Duration(days: 7));
      case monthly:
        return _shiftMonths(due, 1);
      case yearly:
        return _shiftMonths(due, 12);
      default:
        return due;
    }
  }

  /// جابه‌جایی ماه در تقویم شمسی؛ اگر روز در ماه کوتاه نبود، آخرین روز ماه.
  static DateTime _shiftMonths(DateTime due, int months) {
    final j = DualDate.jalali(due);
    final total = (j.year * 12 + (j.month - 1)) + months;
    final year = total ~/ 12;
    final month = total % 12 + 1;
    final length = DualDate.jalaliMonthLength(year, month);
    final day = j.day > length ? length : j.day;
    // سال و ماه بالا شمسی هستند؛ اول به تاریخ میلادی تبدیل می‌شوند.
    final date = DualDate.jalaliToDate(year, month, day);
    return DateTime(date.year, date.month, date.day, due.hour, due.minute);
  }
}
