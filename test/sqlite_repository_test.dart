// Teste le vrai schéma SQLite sur le poste de dev (sqflite_common_ffi).
// Nécessite la bibliothèque système libsqlite3 (présente par défaut sur
// macOS et la plupart des Linux ; sous Windows, voir la doc de sqflite_common_ffi).
import 'dart:io';

import 'package:campusflow/data/app_database.dart';
import 'package:campusflow/data/mappers.dart';
import 'package:campusflow/data/sqlite_campus_repository.dart';
import 'package:campusflow_models/campusflow_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Database db;
  late SqliteCampusRepository repo;
  final now = DateTime(2026, 12, 10, 9);

  setUp(() async {
    db = await AppDatabase.open(path: inMemoryDatabasePath, clock: () => now);
    repo = SqliteCampusRepository(db);
  });

  tearDown(() async => db.close());

  group('création', () {
    test('première ouverture : cours, utilisateur et tâches de démo', () async {
      final courses = await repo.courses();
      expect(courses.map((c) => c.id), containsAll(['c1', 'c2']));

      final user = await repo.user();
      expect(user, isNotNull);
      expect(user!.courseIds, ['c1', 'c2']);

      final tasks = await repo.tasks();
      expect(tasks, isNotEmpty);
      final sorted = [...tasks]..sort((a, b) => a.dueDate.compareTo(b.dueDate));
      expect(tasks.map((t) => t.id), sorted.map((t) => t.id));

      // Une des tâches de démo porte une priorité et des notes.
      final tp = tasks.firstWhere((t) => t.id == 'demo-2');
      expect(tp.priority, TaskPriority.high);
      expect(tp.notes, isNotEmpty);
    });

    test('sans tâches de démo, la table est vide', () async {
      await db.close();
      db = await AppDatabase.open(
        path: inMemoryDatabasePath,
        clock: () => now,
        seedDemoTasks: false,
      );
      repo = SqliteCampusRepository(db);
      expect(await repo.tasks(), isEmpty);
      expect(await repo.courses(), isNotEmpty);
    });

    test('version du schéma', () async {
      expect(await db.getVersion(), AppDatabase.version);
      expect(AppDatabase.version, 2);
    });
  });

  group('tâches', () {
    test('insertion, relecture, case cochée, suppression', () async {
      final task = Task(
        id: 'x1',
        title: 'Rendre le TP',
        courseId: 'c1',
        dueDate: DateTime(2026, 12, 11, 23, 59),
      );
      await repo.insertTask(task);

      var found = (await repo.tasks()).firstWhere((t) => t.id == 'x1');
      expect(found.title, 'Rendre le TP');
      expect(found.dueDate, DateTime(2026, 12, 11, 23, 59));
      expect(found.isDone, isFalse);
      expect(found.priority, TaskPriority.normal);
      expect(found.reminders, isEmpty);

      await repo.setTaskDone('x1', true);
      found = (await repo.tasks()).firstWhere((t) => t.id == 'x1');
      expect(found.isDone, isTrue);

      await repo.deleteTask('x1');
      expect((await repo.tasks()).where((t) => t.id == 'x1'), isEmpty);
    });

    test('priorité, notes et rappels font l’aller-retour', () async {
      final task = Task(
        id: 'x3',
        title: 'Exposé',
        courseId: 'c2',
        dueDate: DateTime(2026, 12, 12, 10),
        priority: TaskPriority.high,
        notes: 'Apporter la clé USB\nSalle B2',
        reminders: const {Reminder.dayBefore, Reminder.dayOf},
      );
      await repo.insertTask(task);

      final found = (await repo.tasks()).firstWhere((t) => t.id == 'x3');
      expect(found.priority, TaskPriority.high);
      expect(found.notes, 'Apporter la clé USB\nSalle B2');
      expect(found.reminders, {Reminder.dayBefore, Reminder.dayOf});
    });

    test('updateTask remplace tous les champs', () async {
      final task = Task(
        id: 'x4',
        title: 'Avant',
        courseId: 'c1',
        dueDate: DateTime(2026, 12, 11, 12),
      );
      await repo.insertTask(task);

      await repo.updateTask(task.copyWith(
        title: 'Après',
        courseId: 'c2',
        dueDate: DateTime(2026, 12, 14, 9, 30),
        priority: TaskPriority.low,
        notes: 'Note',
        reminders: const {Reminder.dayOf},
      ));

      final found = (await repo.tasks()).firstWhere((t) => t.id == 'x4');
      expect(found.title, 'Après');
      expect(found.courseId, 'c2');
      expect(found.dueDate, DateTime(2026, 12, 14, 9, 30));
      expect(found.priority, TaskPriority.low);
      expect(found.notes, 'Note');
      expect(found.reminders, {Reminder.dayOf});
    });

    test('masque des rappels', () {
      expect(remindersToMask(const {}), 0);
      expect(remindersToMask(const {Reminder.dayBefore}), 1);
      expect(remindersToMask(const {Reminder.dayOf}), 2);
      expect(remindersToMask(const {Reminder.dayBefore, Reminder.dayOf}), 3);
      expect(remindersFromMask(3), {Reminder.dayBefore, Reminder.dayOf});
      expect(remindersFromMask(0), isEmpty);
    });

    test('clé étrangère : un cours inconnu est refusé', () async {
      final orphan = Task(
        id: 'x2',
        title: 'Sans cours',
        courseId: 'inconnu',
        dueDate: DateTime(2026, 12, 11),
      );
      await expectLater(
        repo.insertTask(orphan),
        throwsA(isA<DatabaseException>()),
      );
    });
  });

  group('cours', () {
    test('insertCourse inscrit le cours à l’utilisateur', () async {
      const course = Course(
        id: 'c9',
        name: 'Réseaux',
        teacher: 'M. Kaboré',
        credits: 5,
      );
      await repo.insertCourse(course, userId: 'u1');

      expect((await repo.courses()).map((c) => c.id), contains('c9'));
      expect((await repo.user())!.courseIds, contains('c9'));
    });

    test('updateCourse', () async {
      await repo.updateCourse(
        const Course(id: 'c1', name: 'Dart avancé', teacher: 'X', credits: 6),
      );
      final c1 = (await repo.courses()).firstWhere((c) => c.id == 'c1');
      expect(c1.name, 'Dart avancé');
      expect(c1.credits, 6);
    });

    test('supprimer un cours supprime ses tâches et son inscription', () async {
      final before = await repo.tasks();
      expect(before.any((t) => t.courseId == 'c1'), isTrue);

      await repo.deleteCourse('c1');

      expect((await repo.tasks()).any((t) => t.courseId == 'c1'), isFalse);
      expect((await repo.user())!.courseIds, ['c2']);
    });
  });

  group('profil et préférences', () {
    test('updateUser change le nom et l’e-mail, pas les cours', () async {
      final user = (await repo.user())!;
      await repo.updateUser(user.copyWith(name: 'Amina K.', email: 'a@campus.bf'));

      final after = (await repo.user())!;
      expect(after.name, 'Amina K.');
      expect(after.email, 'a@campus.bf');
      expect(after.courseIds, user.courseIds);
    });

    test('préférences : valeur absente, écriture, remplacement', () async {
      expect(await repo.setting('variant'), isNull);
      await repo.putSetting('variant', 'week');
      expect(await repo.setting('variant'), 'week');
      await repo.putSetting('variant', 'course');
      expect(await repo.setting('variant'), 'course');
    });
  });

  group('migration v1 → v2', () {
    test('conserve les tâches existantes et ajoute les valeurs par défaut', () async {
      final dir = await Directory.systemTemp.createTemp('campusflow_migration');
      addTearDown(() => dir.delete(recursive: true));
      final path = p.join(dir.path, 'ancienne.db');

      // Base telle que l'app v1 la créait (sans priority/notes/reminders).
      final old = await databaseFactory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 1,
          onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
          onCreate: (db, _) async {
            await db.execute('CREATE TABLE users (id TEXT PRIMARY KEY, '
                'name TEXT NOT NULL, email TEXT NOT NULL)');
            await db.execute('CREATE TABLE courses (id TEXT PRIMARY KEY, '
                'name TEXT NOT NULL, teacher TEXT NOT NULL, '
                'credits INTEGER NOT NULL CHECK (credits >= 0))');
            await db.execute('CREATE TABLE user_courses ('
                'user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE, '
                'course_id TEXT NOT NULL REFERENCES courses(id) ON DELETE CASCADE, '
                'PRIMARY KEY (user_id, course_id))');
            await db.execute('CREATE TABLE tasks (id TEXT PRIMARY KEY, '
                'title TEXT NOT NULL, '
                'course_id TEXT NOT NULL REFERENCES courses(id) ON DELETE CASCADE, '
                'due_date TEXT NOT NULL, '
                'is_done INTEGER NOT NULL DEFAULT 0 CHECK (is_done IN (0, 1)))');
            await db.execute('CREATE TABLE settings (setting_key TEXT PRIMARY KEY, '
                'setting_value TEXT NOT NULL)');
            await db.insert('courses', {
              'id': 'c1',
              'name': 'Programmation mobile',
              'teacher': 'M. Ouédraogo',
              'credits': 4,
            });
            await db.insert('tasks', {
              'id': 'old-1',
              'title': 'Tâche de la v1',
              'course_id': 'c1',
              'due_date': '2026-12-11T12:00:00.000',
              'is_done': 1,
            });
          },
        ),
      );
      expect(await old.getVersion(), 1);
      await old.close();

      // Ouverture par la v2 : onUpgrade doit s'exécuter, pas onCreate.
      final upgraded = await AppDatabase.open(path: path, clock: () => now);
      addTearDown(upgraded.close);
      expect(await upgraded.getVersion(), 2);

      final tasks = await SqliteCampusRepository(upgraded).tasks();
      expect(tasks.length, 1, reason: 'pas de tâches de démo ajoutées');
      final t = tasks.single;
      expect(t.id, 'old-1');
      expect(t.title, 'Tâche de la v1');
      expect(t.isDone, isTrue);
      expect(t.priority, TaskPriority.normal);
      expect(t.notes, '');
      expect(t.reminders, isEmpty);
    });
  });
}
