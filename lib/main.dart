import 'package:flutter/material.dart';
import 'package:workmanager/workmanager.dart';
import 'services/storage_service.dart';
import 'services/notification_service.dart';
import 'services/background_service.dart';
import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Workmanager().initialize(callbackDispatcher);
  await Workmanager().registerPeriodicTask(
    'reminderChecker',
    periodicTaskName,
    frequency: const Duration(minutes: 15),
    constraints: Constraints(),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.replace,
  );

  await StorageService().database;
  await NotificationService.init();
  runApp(const BookmarkNotesApp());
}
