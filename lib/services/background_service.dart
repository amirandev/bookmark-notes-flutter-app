import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:workmanager/workmanager.dart';
import '../models/reminder.dart';

const String _dbName = 'bookmark_notes.db';
const String periodicTaskName = 'checkReminders';

final FlutterLocalNotificationsPlugin _notifPlugin = FlutterLocalNotificationsPlugin();

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    if (task == periodicTaskName) {
      await _checkAndNotify();
    }
    return Future.value(true);
  });
}

Future<void> _checkAndNotify() async {
  try {
    WidgetsFlutterBinding.ensureInitialized();

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _notifPlugin.initialize(
      const InitializationSettings(android: androidSettings, iOS: DarwinInitializationSettings()),
    );

    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, _dbName);
    final db = await openDatabase(path);

    final rows = await db.query('reminders',
      where: 'isActive = ? AND isCompleted = ?',
      whereArgs: [1, 0],
    );

    final now = DateTime.now();
    for (final row in rows) {
      final reminder = Reminder.fromJson(row);
      final scheduledAt = reminder.scheduledAt;
      final diff = now.difference(scheduledAt);

      if (diff.inMinutes >= 0 && diff.inMinutes < 60) {
        await _notifPlugin.show(
          reminder.id.hashCode,
          reminder.title,
          reminder.notes ?? 'Reminder',
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'reminders',
              'Reminders',
              channelDescription: 'Scheduled reminders',
              importance: Importance.high,
              priority: Priority.high,
              enableVibration: true,
              playSound: true,
            ),
            iOS: DarwinNotificationDetails(),
          ),
        );
      }
    }

    await db.close();
  } catch (_) {}
}
