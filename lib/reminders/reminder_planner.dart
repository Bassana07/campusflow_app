import 'package:campusflow_models/campusflow_models.dart';

import '../core/dates.dart';

/// Une notification à programmer.
class PlannedReminder {
  const PlannedReminder({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
  });

  /// Identifiant Android de la notification (stable, voir [reminderId]).
  final int id;

  /// Moment où elle doit s'afficher (heure locale).
  final DateTime at;

  final String title;
  final String body;

  @override
  String toString() => 'PlannedReminder($id, $at, $title)';
}

/// Hash FNV-1a 30 bits d'une chaîne.
///
/// `String.hashCode` change d'une exécution à l'autre : il ne convient pas
/// pour retrouver une notification programmée plus tôt. Celui-ci est stable.
int stableHash(String value) {
  var h = 0x811c9dc5;
  for (final unit in value.codeUnits) {
    h ^= unit;
    h = (h * 0x01000193) & 0xffffffff;
  }
  return h & 0x3fffffff;
}

/// Identifiant de notification pour (tâche, rappel). Toujours dans
/// [0, 2^31 − 1], donc accepté par Android.
int reminderId(String taskId, Reminder reminder) =>
    stableHash(taskId) * 2 + reminder.index;

/// Tous les identifiants possibles pour une tâche (pour pouvoir les annuler).
List<int> reminderIdsFor(String taskId) =>
    [for (final r in Reminder.values) reminderId(taskId, r)];

/// Heure d'un rappel pour une échéance donnée.
DateTime reminderTime(Reminder reminder, DateTime dueDate) {
  switch (reminder) {
    case Reminder.dayBefore:
      return DateTime(dueDate.year, dueDate.month, dueDate.day - 1, 18);
    case Reminder.dayOf:
      return DateTime(dueDate.year, dueDate.month, dueDate.day, 8);
  }
}

/// Rappels à programmer pour [task].
///
/// Règles :
///  - rien si la tâche est faite ou n'a aucun rappel ;
///  - un rappel déjà passé n'est pas programmé ;
///  - un rappel qui tomberait à ou après l'échéance est ignoré
///    (ex. « jour J 8 h » pour une échéance à 8 h).
List<PlannedReminder> planReminders(
  Task task, {
  required String courseName,
  required DateTime now,
}) {
  if (task.isDone || task.reminders.isEmpty) return const [];

  final planned = <PlannedReminder>[];
  for (final reminder in task.reminders) {
    final at = reminderTime(reminder, task.dueDate);
    if (!at.isAfter(now) || !at.isBefore(task.dueDate)) continue;
    planned.add(
      PlannedReminder(
        id: reminderId(task.id, reminder),
        at: at,
        title: reminder == Reminder.dayBefore
            ? 'À rendre demain'
            : "À rendre aujourd'hui",
        body: '${task.title} · $courseName · ${timeLabel(task.dueDate)}',
      ),
    );
  }
  planned.sort((a, b) => a.at.compareTo(b.at));
  return planned;
}
