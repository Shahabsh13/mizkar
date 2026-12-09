import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../data/models/task.dart';

/// واکنش به دکمه‌های داخل اعلان.
///
/// [actionId] یکی از [NotificationService.doneAction]،
/// [NotificationService.snoozeAction] یا رشتهٔ خالی است (فقط باز شدن اپ).
typedef NotificationActionHandler =
    Future<void> Function(String taskId, String actionId);

/// آلارم‌های محلی تسک‌ها.
///
/// نکتهٔ اندروید: از اندروید ۱۲ به بعد برای آلارم دقیق مجوز
/// `SCHEDULE_EXACT_ALARM` لازم است و بعضی برندها (شیائومی/هواوی) به
/// بهینه‌سازی باتری هم نیاز دارند. بدون آن، آلارم چند دقیقه دیر می‌رسد.
///
/// دو دکمهٔ «انجام شد» و «تعویق» با `showsUserInterface: true` ساخته
/// می‌شوند؛ یعنی اندروید اپ را باز می‌کند و همان‌جا کار انجام می‌شود. عمداً
/// از handler پس‌زمینه استفاده نمی‌کنیم: `sqflite` و `path_provider` در
/// isolate پس‌زمینهٔ اعلان به پایگاه داده دسترسی ندارند و نتیجه‌اش
/// «دکمه زده شد ولی هیچ اتفاقی نیفتاد» است.
class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const String doneAction = 'done';
  static const String snoozeAction = 'snooze';

  static const AndroidNotificationDetails _androidDetails =
      AndroidNotificationDetails(
        'tasks',
        'یادآور تسک‌ها',
        channelDescription: 'آلارم کارهای دارای ساعت',
        importance: Importance.max,
        priority: Priority.high,
        actions: <AndroidNotificationAction>[
          AndroidNotificationAction(
            doneAction,
            'انجام شد',
            showsUserInterface: true,
            cancelNotification: true,
          ),
          AndroidNotificationAction(
            snoozeAction,
            'تعویق ۱ ساعت',
            showsUserInterface: true,
            cancelNotification: true,
          ),
        ],
      );

  NotificationActionHandler? _onAction;
  bool _ready = false;

  Future<void> init({NotificationActionHandler? onAction}) async {
    if (onAction != null) _onAction = onAction;
    if (_ready) return;
    try {
      tzdata.initializeTimeZones();
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));

      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        ),
      );
      await _plugin.initialize(
        settings,
        onDidReceiveNotificationResponse: (response) =>
            _dispatch(response.payload, response.actionId),
      );
      _ready = true;
    } catch (error) {
      debugPrint('NotificationService.init failed: $error');
    }
  }

  /// اگر اپ از روی لمس اعلان سرد باز شده باشد، همان کنش را انجام می‌دهد.
  Future<void> handleLaunch() async {
    await init();
    try {
      final details = await _plugin.getNotificationAppLaunchDetails();
      if (details == null || !details.didNotificationLaunchApp) return;
      final response = details.notificationResponse;
      await _dispatch(response?.payload, response?.actionId);
    } catch (error) {
      debugPrint('handleLaunch failed: $error');
    }
  }

  Future<void> _dispatch(String? payload, String? actionId) async {
    if (payload == null || payload.isEmpty) return;
    final handler = _onAction;
    if (handler == null) return;
    await handler(payload, actionId ?? '');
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
        payload: task.id,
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
