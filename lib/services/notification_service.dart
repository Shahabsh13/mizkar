import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../data/models/task.dart';

/// آلارم‌های محلی تسک‌ها.
///
/// نکتهٔ اندروید: از اندروید ۱۲ به بعد برای آلارم دقیق مجوز
/// `SCHEDULE_EXACT_ALARM` لازم است و بعضی برندها (شیائومی/هواوی) به
/// بهینه‌سازی باتری هم نیاز دارند. بدون آن، آلارم چند دقیقه دیر می‌رسد.
class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const AndroidNotificationDetails _androidDetails =
      AndroidNotificationDetails(
        'tasks',
        'یادآور تسک‌ها',
        channelDescription: 'آلارم کارهای دارای ساعت',
        importance: Importance.max,
        priority: Priority.high,
      );

  bool _ready = false;

  Future<void> init() async {
    if (_ready) return;
    try {
      tzdata.initializeTimeZones();
      final zoneName = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zoneName));

      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        ),
      );
      await _plugin.initialize(settings);
      _ready = true;
    } catch (error) {
      debugPrint('NotificationService.init failed: $error');
    }
  }

  Future<void> requestPermissions() async {
    await init();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.requestNotificationsPermission();
    await android?.requestExactAlarmsPermission();
  }

  /// زمان‌بندی آلارم برای یک تسک. هر تسک شناسهٔ ثابتی بر اساس هش رشته‌ای
  /// دارد تا زمان‌بندی دوباره، آلارم قبلی را جایگزین کند.
  Future<void> scheduleTask(Task task) async {
    await init();
    final remindAt = task.remindAt ?? task.dueAt;
    if (remindAt == null) return;
    if (remindAt.isBefore(DateTime.now())) return;

    try {
      await _plugin.zonedSchedule(
        _idFor(task.id),
        task.title,
        'یادآور کار',
        tz.TZDateTime.from(remindAt, tz.local),
        const NotificationDetails(android: _androidDetails),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (error) {
      debugPrint('scheduleTask failed: $error');
    }
  }

  Future<void> cancelForTask(String taskId) async {
    try {
      await _plugin.cancel(_idFor(taskId));
    } catch (error) {
      debugPrint('cancelForTask failed: $error');
    }
  }

  Future<void> cancelAll() async {
    try {
      await _plugin.cancelAll();
    } catch (_) {}
  }

  int _idFor(String taskId) => taskId.hashCode & 0x7fffffff;
}
