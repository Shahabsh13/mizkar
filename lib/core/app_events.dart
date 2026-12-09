import 'package:flutter/foundation.dart';

/// یک نقطهٔ مرکزی برای اعلام «داده تغییر کرد».
///
/// هر صفحه‌ای که از دیتابیس می‌خواند خود را داخل `ValueListenableBuilder`
/// روی همین notifier می‌گذارد، و هر عملیات نوشتن با [bump] اعلام می‌کند که
/// داده‌ها کهنه شده‌اند. این کار همگام‌سازی دوسویهٔ تسک‌ها بین داشبورد و
/// ویرایشگر را بدون any state manager سنگین ممکن می‌کند.
class AppEvents {
  AppEvents._();

  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  static void bump() => revision.value++;
}
