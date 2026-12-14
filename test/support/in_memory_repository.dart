import 'package:campusflow/data/campus_repository.dart';
import 'package:campusflow/reminders/reminder_planner.dart';
import 'package:campusflow/reminders/reminder_service.dart';
import 'package:campusflow_models/campusflow_models.dart';

/// Dépôt en mémoire pour tester le contrôleur et l'UI sans SQLite.
///
/// Reproduit les règles de la base : un cours supprimé emporte ses tâches et
/// ses inscriptions (ON DELETE CASCADE).
class InMemoryCampusRepository implements CampusRepository {
  InMemoryCampusRepository({
    List<Task> tasks = const [],
    List<Course>? courses,
    User? user,
  })  : _tasks = List.of(tasks),
        _courses = List.of(courses ?? _defaultCourses),
        _user = user ?? _defaultUser;

  static const _defaultCourses = [
    Course(id: 'c1', name: 'Programmation mobile', teacher: 'M. Ouédraogo', credits: 4),
    Course(id: 'c2', name: 'Bases de données', teacher: 'Mme Sawadogo', credits: 3),
  ];
  static const _defaultUser = User(
    id: 'u1',
    name: 'Amina Traoré',
    email: 'amina@campus.bf',
    courseIds: ['c1', 'c2'],
  );

  final List<Task> _tasks;
  final List<Course> _courses;
  User _user;
  final Map<String, String> _settings = {};

  List<Task> get storedTasks => List.unmodifiable(_tasks);
  List<Course> get storedCourses => List.unmodifiable(_courses);
  User get storedUser => _user;
  Map<String, String> get storedSettings => Map.unmodifiable(_settings);

  @override
  Future<List<Course>> courses() async =>
      List.of(_courses)..sort((a, b) => a.name.compareTo(b.name));

  @override
  Future<void> insertCourse(Course course, {String? userId}) async {
    _courses.add(course);
    if (userId != null && userId == _user.id) {
      _user = _user.copyWith(courseIds: [..._user.courseIds, course.id]);
    }
  }

  @override
  Future<void> updateCourse(Course course) async {
    final i = _courses.indexWhere((c) => c.id == course.id);
    if (i >= 0) _courses[i] = course;
  }

  @override
  Future<void> deleteCourse(String id) async {
    _courses.removeWhere((c) => c.id == id);
    _tasks.removeWhere((t) => t.courseId == id);
    _user = _user.copyWith(
      courseIds: _user.courseIds.where((c) => c != id).toList(),
    );
  }

  @override
  Future<User?> user() async => _user;

  @override
  Future<void> updateUser(User user) async {
    _user = _user.copyWith(name: user.name, email: user.email);
  }

  @override
  Future<List<Task>> tasks() async =>
      List.of(_tasks)..sort((a, b) => a.dueDate.compareTo(b.dueDate));

  @override
  Future<void> insertTask(Task task) async {
    _tasks.removeWhere((t) => t.id == task.id);
    _tasks.add(task);
  }

  @override
  Future<void> updateTask(Task task) async {
    final i = _tasks.indexWhere((t) => t.id == task.id);
    if (i >= 0) _tasks[i] = task;
  }

  @override
  Future<void> setTaskDone(String id, bool isDone) async {
    final i = _tasks.indexWhere((t) => t.id == id);
    if (i >= 0) _tasks[i] = _tasks[i].copyWith(isDone: isDone);
  }

  @override
  Future<void> deleteTask(String id) async {
    _tasks.removeWhere((t) => t.id == id);
  }

  @override
  Future<String?> setting(String key) async => _settings[key];

  @override
  Future<void> putSetting(String key, String value) async {
    _settings[key] = value;
  }
}

/// Faux service de rappels qui garde la trace de ce qui est programmé.
class RecordingReminderService implements ReminderService {
  /// Rappels actuellement programmés, par identifiant de notification.
  final Map<int, PlannedReminder> scheduled = {};
  int permissionRequests = 0;
  int tests = 0;
  int replaceAllCalls = 0;

  /// Rappels programmés pour une tâche.
  List<PlannedReminder> forTask(String taskId) => [
        for (final id in reminderIdsFor(taskId))
          if (scheduled[id] != null) scheduled[id]!,
      ];

  @override
  Future<void> init() async {}

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return true;
  }

  @override
  Future<void> replaceAll(List<PlannedReminder> plans) async {
    replaceAllCalls++;
    scheduled
      ..clear()
      ..addEntries(plans.map((p) => MapEntry(p.id, p)));
  }

  @override
  Future<void> replaceForTask(String taskId, List<PlannedReminder> plans) async {
    for (final id in reminderIdsFor(taskId)) {
      scheduled.remove(id);
    }
    for (final p in plans) {
      scheduled[p.id] = p;
    }
  }

  @override
  Future<void> showTest() async {
    tests++;
  }
}
