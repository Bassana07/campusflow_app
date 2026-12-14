import 'reminder_planner.dart';

/// Programmation des notifications locales.
///
/// Abstraite pour que le contrôleur et les tests ne dépendent pas du plugin
/// Android : `LocalReminderService` en production, `NoopReminderService` ou
/// un faux service dans les tests.
abstract class ReminderService {
  /// Prépare le plugin (idempotent).
  Future<void> init();

  /// Demande l'autorisation d'afficher des notifications (Android 13+).
  /// Renvoie `true` si elle est accordée.
  Future<bool> requestPermission();

  /// Annule tout puis programme exactement [plans].
  /// Appelé au démarrage : la base SQLite est la source de vérité.
  Future<void> replaceAll(List<PlannedReminder> plans);

  /// Annule les rappels de [taskId] puis programme [plans].
  Future<void> replaceForTask(String taskId, List<PlannedReminder> plans);

  /// Affiche tout de suite une notification d'essai.
  Future<void> showTest();
}

/// Service qui ne fait rien (tests, plateformes sans notifications).
class NoopReminderService implements ReminderService {
  const NoopReminderService();

  @override
  Future<void> init() async {}

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<void> replaceAll(List<PlannedReminder> plans) async {}

  @override
  Future<void> replaceForTask(String taskId, List<PlannedReminder> plans) async {}

  @override
  Future<void> showTest() async {}
}
