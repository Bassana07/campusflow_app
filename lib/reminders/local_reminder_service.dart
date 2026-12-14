import 'package:flutter_local_notifications/flutter_local_notifications.dart' as fln;
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'reminder_planner.dart';
import 'reminder_service.dart';

/// Rappels via `flutter_local_notifications` (Android, sans réseau).
///
/// Les notifications sont programmées en mode « inexact » : Android peut les
/// décaler de quelques minutes pour économiser la batterie, mais cela
/// n'exige aucune permission spéciale (pas d'« alarmes exactes »).
class LocalReminderService implements ReminderService {
  final fln.FlutterLocalNotificationsPlugin _plugin =
      fln.FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _testId = 2147483647;

  static const _details = fln.NotificationDetails(
    android: fln.AndroidNotificationDetails(
      'deadlines',
      'Rappels d’échéances',
      channelDescription: 'Rappels la veille et le jour des échéances',
      importance: fln.Importance.high,
      priority: fln.Priority.high,
    ),
  );

  @override
  Future<void> init() async {
    if (_ready) return;
    tz_data.initializeTimeZones();
    await _plugin.initialize(
      const fln.InitializationSettings(
        android: fln.AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _ready = true;
  }

  @override
  Future<bool> requestPermission() async {
    await init();
    final android = _plugin.resolvePlatformSpecificImplementation<
        fln.AndroidFlutterLocalNotificationsPlugin>();
    final granted = await android?.requestNotificationsPermission();
    return granted ?? false;
  }

  Future<void> _schedule(PlannedReminder plan) {
    // `TZDateTime.from(..., UTC)` conserve l'instant exact : inutile de
    // connaître le fuseau de l'appareil pour une notification ponctuelle.
    return _plugin.zonedSchedule(
      plan.id,
      plan.title,
      plan.body,
      tz.TZDateTime.from(plan.at, tz.UTC),
      _details,
      androidScheduleMode: fln.AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  @override
  Future<void> replaceAll(List<PlannedReminder> plans) async {
    await init();
    await _plugin.cancelAll();
    for (final plan in plans) {
      await _schedule(plan);
    }
  }

  @override
  Future<void> replaceForTask(String taskId, List<PlannedReminder> plans) async {
    await init();
    for (final id in reminderIdsFor(taskId)) {
      await _plugin.cancel(id);
    }
    for (final plan in plans) {
      await _schedule(plan);
    }
  }

  @override
  Future<void> showTest() async {
    await init();
    await _plugin.show(
      _testId,
      'CampusFlow',
      'Les rappels fonctionnent.',
      _details,
    );
  }
}
