import 'package:campusflow_models/campusflow_models.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'demo_data.dart';
import 'mappers.dart';

/// Insère quelques tâches de démonstration au tout premier lancement.
const bool kSeedDemoTasks = true;

/// Ouverture, schéma et migrations de la base SQLite locale (`campusflow.db`).
///
/// Tout est stocké sur l'appareil : aucune connexion réseau n'est utilisée.
///
/// Historique du schéma :
///  - v1 : users, courses, user_courses, tasks, settings
///  - v2 : tasks gagne `priority`, `notes` et `reminders`
class AppDatabase {
  AppDatabase._();

  static const int version = 2;
  static const String fileName = 'campusflow.db';

  /// Ouvre (et crée ou migre si besoin) la base.
  ///
  /// - [path] : chemin personnalisé (ex. `inMemoryDatabasePath` dans les tests).
  /// - [clock] : horloge utilisée pour dater les tâches de démo.
  static Future<Database> open({
    String? path,
    DateTime Function()? clock,
    bool seedDemoTasks = kSeedDemoTasks,
  }) async {
    final dbPath = path ?? p.join(await getDatabasesPath(), fileName);

    // Les données initiales viennent du FakeRepository de campusflow_models :
    // cours et utilisateur sont chargés une seule fois, à la création.
    const source = FakeRepository(latency: Duration.zero);
    final courses = await source.fetchCourses();
    final user = await source.fetchUser();
    final demoTasks = seedDemoTasks
        ? buildDemoTasks(courses, (clock ?? DateTime.now)())
        : <Task>[];

    return openDatabase(
      dbPath,
      version: version,
      singleInstance: path == null,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, _) async {
        await _createSchema(db);
        await _seed(db, courses: courses, user: user, tasks: demoTasks);
      },
      onUpgrade: _upgrade,
    );
  }

  /// Migrations successives : chaque palier ne s'exécute que si la base
  /// installée est plus ancienne que lui.
  static Future<void> _upgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
        'ALTER TABLE tasks ADD COLUMN priority INTEGER NOT NULL DEFAULT 1',
      );
      await db.execute("ALTER TABLE tasks ADD COLUMN notes TEXT NOT NULL DEFAULT ''");
      await db.execute(
        'ALTER TABLE tasks ADD COLUMN reminders INTEGER NOT NULL DEFAULT 0',
      );
    }
  }

  static Future<void> _createSchema(Database db) async {
    final batch = db.batch();
    batch.execute('''
      CREATE TABLE users (
        id    TEXT PRIMARY KEY,
        name  TEXT NOT NULL,
        email TEXT NOT NULL
      )''');
    batch.execute('''
      CREATE TABLE courses (
        id      TEXT PRIMARY KEY,
        name    TEXT NOT NULL,
        teacher TEXT NOT NULL,
        credits INTEGER NOT NULL CHECK (credits >= 0)
      )''');
    batch.execute('''
      CREATE TABLE user_courses (
        user_id   TEXT NOT NULL REFERENCES users(id)   ON DELETE CASCADE,
        course_id TEXT NOT NULL REFERENCES courses(id) ON DELETE CASCADE,
        PRIMARY KEY (user_id, course_id)
      )''');
    batch.execute('''
      CREATE TABLE tasks (
        id        TEXT PRIMARY KEY,
        title     TEXT NOT NULL,
        course_id TEXT NOT NULL REFERENCES courses(id) ON DELETE CASCADE,
        due_date  TEXT NOT NULL,
        is_done   INTEGER NOT NULL DEFAULT 0 CHECK (is_done IN (0, 1)),
        priority  INTEGER NOT NULL DEFAULT 1,
        notes     TEXT NOT NULL DEFAULT '',
        reminders INTEGER NOT NULL DEFAULT 0
      )''');
    batch.execute('CREATE INDEX idx_tasks_due_date ON tasks(due_date)');
    batch.execute('CREATE INDEX idx_tasks_course   ON tasks(course_id)');
    batch.execute('''
      CREATE TABLE settings (
        setting_key   TEXT PRIMARY KEY,
        setting_value TEXT NOT NULL
      )''');
    await batch.commit(noResult: true);
  }

  static Future<void> _seed(
    Database db, {
    required List<Course> courses,
    required User user,
    required List<Task> tasks,
  }) async {
    final batch = db.batch();
    for (final course in courses) {
      batch.insert('courses', courseToRow(course));
    }
    batch.insert('users', {
      'id': user.id,
      'name': user.name,
      'email': user.email,
    });
    for (final courseId in user.courseIds) {
      batch.insert('user_courses', {
        'user_id': user.id,
        'course_id': courseId,
      });
    }
    for (final task in tasks) {
      batch.insert('tasks', taskToRow(task));
    }
    await batch.commit(noResult: true);
  }
}
