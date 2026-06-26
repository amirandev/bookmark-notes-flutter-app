import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;

class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static const String _channelId = 'reminders';
  static const String _channelName = 'Reminders';
  static const String _channelDesc = 'Scheduled reminders';

  static Future<void> init() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      const InitializationSettings(android: androidSettings, iOS: iosSettings),
      onDidReceiveNotificationResponse: (_) {},
    );

    await _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();

    _initialized = true;
  }

  static AndroidNotificationDetails get _androidDetails =>
      AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDesc,
        importance: Importance.high,
        priority: Priority.high,
        enableVibration: true,
        playSound: true,
      );

  static NotificationDetails get _details =>
      NotificationDetails(android: _androidDetails, iOS: const DarwinNotificationDetails());

  static Future<String?> showTestNotification() async {
    try {
      final granted = await _plugin
              .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin>()
              ?.requestNotificationsPermission() ??
          false;
      if (!granted) return 'Notification permission not granted';

      await _plugin.show(0, 'Test Notification',
          'If you see this, notifications work!', _details);
      return null;
    } catch (e) {
      return 'Error: $e';
    }
  }

  static Future<String?> scheduleReminder({
    required int id,
    required String title,
    required String? body,
    required DateTime scheduledAt,
    String repeatType = 'none',
    String? repeatDays,
  }) async {
    try {
      await cancelReminder(id);

      if (repeatType == 'daily') {
        await _scheduleDaily(id, title, body, scheduledAt);
      } else if (repeatType == 'weekly' &&
          repeatDays != null &&
          repeatDays.isNotEmpty) {
        await _scheduleWeekly(id, title, body, scheduledAt, repeatDays);
      } else {
        await _scheduleOnce(id, title, body, scheduledAt);
      }
      return null;
    } catch (e) {
      return 'Schedule error: $e';
    }
  }

  static Future<void> _showNow(
      int id, String title, String? body) async {
    await _plugin.show(id, title, body ?? '', _details);
  }

  static Future<void> _scheduleOnce(int id, String title, String? body,
      DateTime scheduledAt) async {
    final now = DateTime.now();
    if (!scheduledAt.isAfter(now)) {
      await _showNow(id, title, body);
      return;
    }

    final diff = scheduledAt.difference(now);
    if (diff.inMinutes < 1) {
      await _showNow(id, title, body);
      return;
    }

    final tzScheduledAt = tz.TZDateTime.from(scheduledAt, tz.local);
    await _plugin.zonedSchedule(
      id,
      title,
      body ?? '',
      tzScheduledAt,
      _details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  static Future<void> _scheduleDaily(int id, String title, String? body,
      DateTime scheduledAt) async {
    final now = tz.TZDateTime.now(tz.local);
    var tzScheduledAt = tz.TZDateTime.from(scheduledAt, tz.local);
    if (!tzScheduledAt.isAfter(now)) {
      tzScheduledAt = tzScheduledAt.add(const Duration(days: 1));
    }
    await _plugin.zonedSchedule(
      id,
      title,
      body ?? '',
      tzScheduledAt,
      _details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  static Future<void> _scheduleWeekly(int id, String title, String? body,
      DateTime scheduledAt, String repeatDays) async {
    final days = repeatDays
        .split(',')
        .map((e) => int.tryParse(e.trim()) ?? 0)
        .toList();
    final now = tz.TZDateTime.now(tz.local);
    final timeOfDay = TimeOfDay.fromDateTime(scheduledAt);
    final baseTime = DateTime(
        now.year, now.month, now.day, timeOfDay.hour, timeOfDay.minute);

    final seen = <int>{};
    for (final day in days) {
      if (seen.contains(day)) continue;
      seen.add(day);

      final targetDate = _nextWeekday(baseTime, day);
      final tzTarget = tz.TZDateTime.from(targetDate, tz.local);
      if (!tzTarget.isAfter(now)) continue;

      await _plugin.zonedSchedule(
        id * 10 + day,
        title,
        body ?? '',
        tzTarget,
        _details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      );
    }
  }

  static DateTime _nextWeekday(DateTime from, int targetDay) {
    final day = targetDay == 7 ? DateTime.sunday : targetDay;
    var diff = day - from.weekday;
    if (diff <= 0) diff += 7;
    return from.add(Duration(days: diff));
  }

  static Future<void> cancelReminder(int id) async {
    await _plugin.cancel(id);
    for (int d = 1; d <= 7; d++) {
      await _plugin.cancel(id * 10 + d);
    }
  }

  static Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }
}
