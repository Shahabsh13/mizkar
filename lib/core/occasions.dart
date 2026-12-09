import 'dates.dart';

/// مناسبت‌های ثابت تقویم شمسی.
///
/// این داده داخل برنامه است، نه در اینترنت. کلید هر مورد `ماه-روز` شمسی است.
/// مناسبت‌های قمری (مثل عید فطر) تاریخ ثابت شمسی ندارند و به تبدیل هجری قمری
/// نیاز دارند؛ در این نسخه نیامده‌اند.
class Occasions {
  Occasions._();

  static const Map<String, String> solar = <String, String>{
    '1-1': 'نوروز',
    '1-2': 'نوروز',
    '1-3': 'نوروز',
    '1-4': 'نوروز',
    '1-12': 'روز جمهوری اسلامی',
    '1-13': 'روز طبیعت',
    '3-14': 'رحلت امام خمینی',
    '3-15': 'قیام ۱۵ خرداد',
    '11-22': 'پیروزی انقلاب اسلامی',
    '12-29': 'روز ملی شدن صنعت نفت',
  };

  /// نام مناسبت این روز، یا `null`.
  static String? nameOn(DateTime date) {
    final j = DualDate.jalali(date);
    return solar['${j.month}-${j.day}'];
  }

  /// جمعه در ایران تعطیل است.
  static bool isWeekend(DateTime date) => date.weekday == DateTime.friday;

  static bool isHoliday(DateTime date) =>
      isWeekend(date) || nameOn(date) != null;

  /// مناسبت‌های یک ماه شمسی به شکل «روز ← نام».
  static Map<int, String> inMonth(int month) {
    final result = <int, String>{};
    solar.forEach((key, name) {
      final parts = key.split('-');
      if (int.tryParse(parts[0]) == month) {
        final day = int.tryParse(parts[1]);
        if (day != null) result[day] = name;
      }
    });
    return result;
  }
}
