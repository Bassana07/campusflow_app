import 'package:campusflow_models/campusflow_models.dart';
import 'package:sqflite/sqflite.dart';

import 'campus_repository.dart';
import 'mappers.dart';

/// Implémentation SQLite de [CampusRepository].
class SqliteCampusRepository implements CampusRepository {
  SqliteCampusRepository(this._db);

  final Database _db;

  // ---------------------------------------------------------------- cours

  @override
  Future<List<Course>> courses() async {
    final rows = await _db.query('courses', orderBy: 'name COLLATE NOCASE');
    return rows.map(courseFromRow).toList();
  }

  @override
  Future<void> insertCourse(Course course, {String? userId}) async {
    await _db.transaction((txn) async {
      await txn.insert('courses', courseToRow(course));
      if (userId != null) {
        await txn.insert('user_courses', {
          'user_id': userId,
          'course_id': course.id,
        });
      }
    });
  }

  @override
  Future<void> updateCourse(Course course) async {
    await _db.update(
      'courses',
      courseToRow(course),
      where: 'id = ?',
      whereArgs: [course.id],
    );
  }

  @override
  Future<void> deleteCourse(String id) async {
    await _db.delete('courses', where: 'id = ?', whereArgs: [id]);
  }

  // ------------------------------------------------------------ utilisateur

  @override
  Future<User?> user() async {
    final rows = await _db.query('users', limit: 1);
    if (rows.isEmpty) return null;
    final row = rows.first;
    final links = await _db.query(
      'user_courses',
      columns: ['course_id'],
      where: 'user_id = ?',
      whereArgs: [row['id']],
      orderBy: 'course_id',
    );
    return User.fromJson({
      'id': row['id'],
      'name': row['name'],
      'email': row['email'],
      'courseIds': [for (final link in links) link['course_id'] as String],
    });
  }

  @override
  Future<void> updateUser(User user) async {
    await _db.update(
      'users',
      {'name': user.name, 'email': user.email},
      where: 'id = ?',
      whereArgs: [user.id],
    );
  }

  // ---------------------------------------------------------------- tâches

  @override
  Future<List<Task>> tasks() async {
    final rows = await _db.query(
      'tasks',
      orderBy: 'due_date ASC, title COLLATE NOCASE ASC',
    );
    return rows.map(taskFromRow).toList();
  }

  @override
  Future<void> insertTask(Task task) async {
    await _db.insert(
      'tasks',
      taskToRow(task),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> updateTask(Task task) async {
    await _db.update(
      'tasks',
      taskToRow(task),
      where: 'id = ?',
      whereArgs: [task.id],
    );
  }

  @override
  Future<void> setTaskDone(String id, bool isDone) async {
    await _db.update(
      'tasks',
      {'is_done': isDone ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> deleteTask(String id) async {
    await _db.delete('tasks', where: 'id = ?', whereArgs: [id]);
  }

  // ------------------------------------------------------------ préférences

  @override
  Future<String?> setting(String key) async {
    final rows = await _db.query(
      'settings',
      columns: ['setting_value'],
      where: 'setting_key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['setting_value'] as String?;
  }

  @override
  Future<void> putSetting(String key, String value) async {
    await _db.insert(
      'settings',
      {'setting_key': key, 'setting_value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
