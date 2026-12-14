import 'package:campusflow/reminders/reminder_planner.dart';
import 'package:campusflow/state/deadlines_controller.dart';
import 'package:campusflow_models/campusflow_models.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/in_memory_repository.dart';

void main() {
  // Jeudi 10 décembre 2026, 9 h : la semaine va du lundi 7 au dimanche 13.
  final now = DateTime(2026, 12, 10, 9);

  Task task(
    String id,
    DateTime due, {
    bool done = false,
    String course = 'c1',
    String title = '',
    String notes = '',
    Set<Reminder> reminders = const {},
  }) =>
      Task(
        id: id,
        title: title.isEmpty ? id : title,
        courseId: course,
        dueDate: due,
        isDone: done,
        notes: notes,
        reminders: reminders,
      );

  Future<(DeadlinesController, InMemoryCampusRepository, RecordingReminderService)>
      build(List<Task> tasks) async {
    final repo = InMemoryCampusRepository(tasks: tasks);
    final reminders = RecordingReminderService();
    final controller = DeadlinesController(
      repo,
      reminders: reminders,
      clock: () => now,
    );
    await controller.load();
    return (controller, repo, reminders);
  }

  group('semaine et retards', () {
    test('sépare semaine en cours, retards et hors-semaine', () async {
      final (c, _, _) = await build([
        task('vieux', DateTime(2026, 12, 3, 18)),
        task('lundi-fait', DateTime(2026, 12, 7, 10), done: true),
        task('hier', DateTime(2026, 12, 9, 18)),
        task('aujourdhui', DateTime(2026, 12, 10, 23, 59)),
        task('dimanche', DateTime(2026, 12, 13, 23, 59)),
        task('semaine-prochaine', DateTime(2026, 12, 14, 8)),
      ]);

      expect(c.weekTasks.map((t) => t.id),
          ['lundi-fait', 'hier', 'aujourdhui', 'dimanche']);
      expect(c.overdueTasks.map((t) => t.id), ['vieux', 'hier']);
      expect(c.weekTotal, 4);
      expect(c.weekDone, 1);
      expect(c.isOverdue(c.weekTasks.first), isFalse);
    });

    test("une tâche du jour même, heure passée, reste « aujourd'hui »", () async {
      final (c, _, _) = await build([task('matin', DateTime(2026, 12, 10, 8))]);
      expect(c.overdueTasks, isEmpty);
      expect(c.tasksOn(DateTime(2026, 12, 10)).length, 1);
    });

    test('courseTasks : semaine + retards du cours uniquement', () async {
      final (c, _, _) = await build([
        task('a', DateTime(2026, 12, 11, 9)),
        task('b', DateTime(2026, 12, 11, 9), course: 'c2'),
        task('retard', DateTime(2026, 11, 20, 9)),
        task('plus-tard', DateTime(2026, 12, 20, 9)),
      ]);

      expect(c.courseTasks('c1').map((t) => t.id), ['retard', 'a']);
      expect(c.courseTasks('c2').map((t) => t.id), ['b']);
      // allTasksOfCourse ignore la date.
      expect(c.allTasksOfCourse('c1').length, 3);
    });

    test('statistiques', () async {
      final (c, _, _) = await build([
        task('a', DateTime(2026, 12, 11), done: true),
        task('b', DateTime(2026, 12, 11)),
        task('retard', DateTime(2026, 12, 1)),
      ]);
      expect(c.totalCount, 3);
      expect(c.doneCount, 1);
      expect(c.overdueCount, 1);
    });
  });

  group('tâches', () {
    test('addTask : visible tout de suite, écrite en base, cours mémorisé', () async {
      final (c, repo, _) = await build([]);

      final added = await c.addTask(
        title: '  Rendre le TP  ',
        courseId: 'c2',
        dueDate: DateTime(2026, 12, 11, 23, 59),
      );

      expect(added.title, 'Rendre le TP');
      expect(c.weekTasks.single.id, added.id);
      expect(repo.storedTasks.single.id, added.id);
      expect(c.defaultCourseId, 'c2');
      expect(repo.storedSettings['lastCourseId'], 'c2');
    });

    test('addTask : priorité, notes et rappels par défaut', () async {
      final (c, repo, _) = await build([]);

      final plain = await c.addTask(
        title: 'Simple',
        courseId: 'c1',
        dueDate: DateTime(2026, 12, 11, 12),
      );
      expect(plain.priority, TaskPriority.normal);
      expect(plain.reminders, {Reminder.dayBefore, Reminder.dayOf});

      final custom = await c.addTask(
        title: 'Exposé',
        courseId: 'c1',
        dueDate: DateTime(2026, 12, 12, 10),
        priority: TaskPriority.high,
        notes: '  Clé USB  ',
        reminders: const {Reminder.dayOf},
      );
      final stored = repo.storedTasks.firstWhere((t) => t.id == custom.id);
      expect(stored.priority, TaskPriority.high);
      expect(stored.notes, 'Clé USB');
      expect(stored.reminders, {Reminder.dayOf});
    });

    test('updateTask : remplace tous les champs et re-trie', () async {
      final (c, repo, _) = await build([
        task('a', DateTime(2026, 12, 11, 9)),
        task('b', DateTime(2026, 12, 12, 9)),
      ]);

      final original = c.weekTasks.first; // a
      await c.updateTask(original.copyWith(
        title: '  Nouveau titre ',
        dueDate: DateTime(2026, 12, 13, 9),
        priority: TaskPriority.high,
        notes: 'Précision',
        courseId: 'c2',
      ));

      expect(c.weekTasks.map((t) => t.id), ['b', 'a']); // a est passée après b
      final stored = repo.storedTasks.firstWhere((t) => t.id == 'a');
      expect(stored.title, 'Nouveau titre');
      expect(stored.priority, TaskPriority.high);
      expect(stored.courseId, 'c2');
      expect(stored.dueDate, DateTime(2026, 12, 13, 9));
    });

    test("toggleDone met à jour l'écran et la base", () async {
      final (c, repo, _) = await build([task('t', DateTime(2026, 12, 11, 12))]);

      await c.toggleDone(c.weekTasks.single);
      expect(c.weekDone, 1);
      expect(repo.storedTasks.single.isDone, isTrue);

      await c.toggleDone(c.weekTasks.single);
      expect(c.weekDone, 0);
      expect(repo.storedTasks.single.isDone, isFalse);
    });

    test('deleteTask puis restoreTask', () async {
      final t = task('t', DateTime(2026, 12, 11, 12));
      final (c, repo, _) = await build([t]);

      await c.deleteTask(t);
      expect(c.weekTasks, isEmpty);
      expect(repo.storedTasks, isEmpty);

      await c.restoreTask(t);
      expect(c.weekTasks.single.id, 't');
      expect(repo.storedTasks.single.id, 't');

      await c.restoreTask(t);
      expect(c.weekTasks.length, 1);
    });
  });

  group('cours et profil', () {
    test('addCourse : visible, écrit, inscrit à l\'utilisateur', () async {
      final (c, repo, _) = await build([]);

      final course = await c.addCourse(
        name: '  Réseaux ',
        teacher: ' M. Kaboré ',
        credits: 5,
      );

      expect(course.name, 'Réseaux');
      expect(course.teacher, 'M. Kaboré');
      expect(c.courses.map((x) => x.id), contains(course.id));
      expect(repo.storedCourses.map((x) => x.id), contains(course.id));
      expect(repo.storedUser.courseIds, contains(course.id));
    });

    test('updateCourse met à jour la liste et la base', () async {
      final (c, repo, _) = await build([]);
      final c1 = c.courseById('c1')!;

      await c.updateCourse(c1.copyWith(name: 'Dart avancé', credits: 6));

      expect(c.courseById('c1')!.name, 'Dart avancé');
      expect(c.courses.firstWhere((x) => x.id == 'c1').credits, 6);
      expect(repo.storedCourses.firstWhere((x) => x.id == 'c1').name, 'Dart avancé');
    });

    test('deleteCourse emporte ses tâches et leurs rappels', () async {
      final (c, repo, reminders) = await build([
        task('a', DateTime(2026, 12, 12, 12), reminders: const {Reminder.dayOf}),
        task('b', DateTime(2026, 12, 12, 12), course: 'c2'),
      ]);
      expect(reminders.forTask('a'), isNotEmpty);

      await c.deleteCourse(c.courseById('c1')!);

      expect(c.courses.map((x) => x.id), ['c2']);
      expect(c.weekTasks.map((t) => t.id), ['b']);
      expect(repo.storedTasks.map((t) => t.id), ['b']);
      expect(reminders.forTask('a'), isEmpty);
    });

    test('updateProfile', () async {
      final (c, repo, _) = await build([]);
      await c.updateProfile(name: '  Amina K. ', email: 'a@campus.bf');
      expect(c.user!.name, 'Amina K.');
      expect(repo.storedUser.name, 'Amina K.');
      expect(repo.storedUser.email, 'a@campus.bf');
    });
  });

  group('recherche', () {
    Future<DeadlinesController> withTasks() async {
      final (c, _, _) = await build([
        task('1', DateTime(2026, 12, 11), title: 'Réviser le modèle relationnel'),
        task('2', DateTime(2026, 12, 12),
            title: 'Rendre le TP', notes: 'Dépôt sur la plateforme', course: 'c1'),
        task('3', DateTime(2026, 12, 1), title: 'Lire un chapitre', course: 'c2'),
        task('4', DateTime(2026, 12, 11), title: 'Quiz', done: true, course: 'c2'),
      ]);
      return c;
    }

    test('ignore accents et majuscules', () async {
      final c = await withTasks();
      expect(c.searchTasks(query: 'REVISER').map((t) => t.id), ['1']);
      expect(c.searchTasks(query: 'modele').map((t) => t.id), ['1']);
    });

    test('cherche aussi dans les notes et le nom du cours', () async {
      final c = await withTasks();
      expect(c.searchTasks(query: 'plateforme').map((t) => t.id), ['2']);
      expect(c.searchTasks(query: 'bases de donnees').map((t) => t.id), ['3', '4']);
    });

    test('filtres d\'état et de cours', () async {
      final c = await withTasks();
      expect(c.searchTasks(filter: TaskFilter.done).map((t) => t.id), ['4']);
      expect(c.searchTasks(filter: TaskFilter.todo).length, 3);
      expect(c.searchTasks(filter: TaskFilter.overdue).map((t) => t.id), ['3']);
      expect(c.searchTasks(courseId: 'c2').map((t) => t.id), ['3', '4']);
      expect(
        c.searchTasks(query: 'quiz', filter: TaskFilter.todo, courseId: 'c2'),
        isEmpty,
      );
    });
  });

  group('rappels', () {
    test('au démarrage, tous les rappels à venir sont reprogrammés', () async {
      final (_, _, reminders) = await build([
        task('a', DateTime(2026, 12, 11, 12),
            reminders: const {Reminder.dayBefore, Reminder.dayOf}),
        task('fait', DateTime(2026, 12, 11, 12),
            done: true, reminders: const {Reminder.dayOf}),
        task('sans', DateTime(2026, 12, 11, 12)),
      ]);

      expect(reminders.replaceAllCalls, 1);
      expect(reminders.forTask('a').length, 2);
      expect(reminders.forTask('fait'), isEmpty);
      expect(reminders.forTask('sans'), isEmpty);
    });

    test('ajout : programme, et demande la permission une seule fois', () async {
      final (c, _, reminders) = await build([]);

      final t1 = await c.addTask(
        title: 'A',
        courseId: 'c1',
        dueDate: DateTime(2026, 12, 12, 12),
      );
      await c.addTask(
        title: 'B',
        courseId: 'c1',
        dueDate: DateTime(2026, 12, 12, 12),
      );

      expect(reminders.forTask(t1.id).length, 2);
      expect(reminders.permissionRequests, 1);
    });

    test('cocher annule les rappels, décocher les reprogramme', () async {
      final (c, _, reminders) = await build([
        task('a', DateTime(2026, 12, 12, 12), reminders: const {Reminder.dayOf}),
      ]);
      expect(reminders.forTask('a').length, 1);

      await c.toggleDone(c.weekTasks.single);
      expect(reminders.forTask('a'), isEmpty);

      await c.toggleDone(c.weekTasks.single);
      expect(reminders.forTask('a').length, 1);
    });

    test("modifier l'échéance déplace le rappel", () async {
      final (c, _, reminders) = await build([
        task('a', DateTime(2026, 12, 12, 12), reminders: const {Reminder.dayOf}),
      ]);
      expect(reminders.forTask('a').single.at, DateTime(2026, 12, 12, 8));

      await c.updateTask(c.weekTasks.single.copyWith(
        dueDate: DateTime(2026, 12, 13, 12),
      ));

      expect(reminders.forTask('a').single.at, DateTime(2026, 12, 13, 8));
    });

    test('supprimer annule, restaurer reprogramme', () async {
      final t = task('a', DateTime(2026, 12, 12, 12),
          reminders: const {Reminder.dayOf});
      final (c, _, reminders) = await build([t]);

      await c.deleteTask(t);
      expect(reminders.forTask('a'), isEmpty);

      await c.restoreTask(t);
      expect(reminders.forTask('a').length, 1);
    });

    test('rappels par défaut : mémorisés et appliqués aux nouvelles tâches', () async {
      final (c, repo, _) = await build([]);

      await c.setDefaultReminders({Reminder.dayOf});
      final added = await c.addTask(
        title: 'X',
        courseId: 'c1',
        dueDate: DateTime(2026, 12, 12, 12),
      );
      expect(added.reminders, {Reminder.dayOf});

      final reopened = DeadlinesController(repo, clock: () => now);
      await reopened.load();
      expect(reopened.defaultReminders, {Reminder.dayOf});
    });

    test('une erreur du service de notifications ne bloque pas la tâche', () async {
      final repo = InMemoryCampusRepository();
      final c = DeadlinesController(
        repo,
        reminders: _FailingReminderService(),
        clock: () => now,
      );
      await c.load();

      await c.addTask(
        title: 'Malgré tout',
        courseId: 'c1',
        dueDate: DateTime(2026, 12, 12, 12),
      );

      expect(repo.storedTasks.single.title, 'Malgré tout');
      expect(c.error, isNull);
    });

    test('identifiants : ceux utilisés pour annuler sont ceux programmés', () async {
      final (_, _, reminders) = await build([
        task('a', DateTime(2026, 12, 12, 12), reminders: const {Reminder.dayOf}),
      ]);
      expect(
        reminders.scheduled.keys.single,
        reminderId('a', Reminder.dayOf),
      );
    });
  });

  group('agenda et préférences', () {
    test('navigation par mois et sélection de jour', () async {
      final (c, _, _) = await build([]);
      expect(c.agendaDay, DateTime(2026, 12, 10));
      expect(c.agendaMonth, DateTime(2026, 12));

      c.agendaShiftMonth(1);
      expect(c.agendaMonth, DateTime(2027, 1));

      c.selectAgendaDay(DateTime(2026, 11, 3));
      expect(c.agendaDay, DateTime(2026, 11, 3));
      expect(c.agendaMonth, DateTime(2026, 11));

      c.agendaGoToToday();
      expect(c.agendaDay, DateTime(2026, 12, 10));
      expect(c.agendaMonth, DateTime(2026, 12));
    });

    test('variante et grille sont mémorisées', () async {
      final (c, repo, _) = await build([]);
      expect(c.variant, DeadlineVariant.list);
      expect(c.showGrid, isTrue);

      await c.setVariant(DeadlineVariant.course);
      await c.setShowGrid(false);

      final reopened = DeadlinesController(repo, clock: () => now);
      await reopened.load();
      expect(reopened.variant, DeadlineVariant.course);
      expect(reopened.showGrid, isFalse);
    });
  });
}

class _FailingReminderService extends RecordingReminderService {
  @override
  Future<void> replaceForTask(String taskId, List<PlannedReminder> plans) {
    throw StateError('notifications indisponibles');
  }
}
