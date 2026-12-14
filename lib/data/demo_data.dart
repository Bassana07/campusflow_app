import 'package:campusflow_models/campusflow_models.dart';

import '../core/dates.dart';

/// Tâches de démonstration, calculées par rapport à [now] pour que l'écran
/// « Échéances » soit toujours rempli au premier lancement.
///
/// Elles ne sont insérées que si `kSeedDemoTasks` est vrai (voir
/// `app_database.dart`). Passez-le à `false` pour livrer l'app avec une base
/// de tâches vide.
List<Task> buildDemoTasks(List<Course> courses, DateTime now) {
  if (courses.isEmpty) return const [];
  final first = courses.first.id;
  final second = courses.length > 1 ? courses[1].id : first;
  final today = dayOf(now);

  DateTime at(int dayOffset, int hour, [int minute = 0]) {
    final d = addDays(today, dayOffset);
    return DateTime(d.year, d.month, d.day, hour, minute);
  }

  return [
    Task(
      id: 'demo-0',
      title: 'Choisir le sujet du projet',
      courseId: first,
      dueDate: at(-2, 17),
      isDone: true,
    ),
    Task(
      id: 'demo-1',
      title: 'Lire le chapitre sur les jointures SQL',
      courseId: second,
      dueDate: at(-1, 18),
    ),
    Task(
      id: 'demo-2',
      title: 'Rendre le TP Dart',
      courseId: first,
      dueDate: at(0, 23, 59),
      priority: TaskPriority.high,
      notes: 'Dépôt sur la plateforme avant minuit.',
    ),
    Task(
      id: 'demo-3',
      title: 'Réviser le modèle relationnel',
      courseId: second,
      dueDate: at(1, 12),
    ),
    Task(
      id: 'demo-4',
      title: "Préparer la démo de l'application",
      courseId: first,
      dueDate: at(2, 10),
    ),
    Task(
      id: 'demo-5',
      title: 'Quiz de bases de données',
      courseId: second,
      dueDate: at(3, 8),
    ),
  ];
}
