import 'package:flutter/material.dart';

import 'app.dart';
import 'data/app_database.dart';
import 'data/sqlite_campus_repository.dart';
import 'reminders/local_reminder_service.dart';
import 'state/deadlines_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Tout est local : une seule base SQLite sur l'appareil, aucun réseau.
  final db = await AppDatabase.open();
  final controller = DeadlinesController(
    SqliteCampusRepository(db),
    reminders: LocalReminderService(),
  );

  runApp(CampusFlowApp(controller: controller));
  controller.load();
}
