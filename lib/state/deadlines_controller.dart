import 'package:campusflow_models/campusflow_models.dart';
import 'package:flutter/foundation.dart';

import '../core/dates.dart';
import '../core/text.dart';
import '../data/campus_repository.dart';
import '../data/mappers.dart';
import '../reminders/reminder_planner.dart';
import '../reminders/reminder_service.dart';

/// Les trois variantes (wireframes) de l'écran « Échéances ».
enum DeadlineVariant {
  /// A : liste groupée par jour.
  list,

  /// B : bande des 7 jours + saisie rapide en bas.
  week,

  /// C : cartes par cours.
  course,
}

/// Filtre d'état pour la recherche.
enum TaskFilter { all, todo, done, overdue }

/// État central de l'app : tâches, cours, profil, préférences, rappels.
///
/// Les modifications sont appliquées tout de suite en mémoire (l'écran
/// réagit instantanément) puis écrites dans SQLite. Si l'écriture échoue,
/// les données sont relues depuis la base et un message est affiché.
/// Les rappels (notifications) sont reprogrammés à chaque changement ; une
/// erreur de notification n'empêche jamais l'enregistrement d'une tâche.
class DeadlinesController extends ChangeNotifier {
  DeadlinesController(
    this._repo, {
    ReminderService reminders = const NoopReminderService(),
    DateTime Function()? clock,
  })  : _reminders = reminders,
        _clock = clock ?? DateTime.now;

  static const _kVariant = 'variant';
  static const _kShowGrid = 'showGrid';
  static const _kLastCourse = 'lastCourseId';
  static const _kDefaultReminders = 'defaultReminders';

  final CampusRepository _repo;
  final ReminderService _reminders;
  final DateTime Function() _clock;

  bool _loading = true;
  String? _error;
  String? _notice;
  List<Task> _tasks = [];
  List<Course> _allCourses = [];
  List<Course> _courses = [];
  User? _user;
  DeadlineVariant _variant = DeadlineVariant.list;
  bool _showGrid = true;
  String? _lastCourseId;
  Set<Reminder> _defaultReminders = {Reminder.dayBefore, Reminder.dayOf};
  late DateTime _selectedDay = today;
  late DateTime _agendaMonth = firstOfMonth(today);
  late DateTime _agendaDay = today;
  bool _permissionAsked = false;
  int _idSeq = 0;

  // ---------------------------------------------------------------- lecture

  bool get loading => _loading;
  String? get error => _error;
  DeadlineVariant get variant => _variant;
  bool get showGrid => _showGrid;
  User? get user => _user;

  /// Rappels cochés par défaut pour une nouvelle tâche.
  Set<Reminder> get defaultReminders => Set.unmodifiable(_defaultReminders);

  /// Cours de l'utilisateur (ceux proposés à l'ajout d'une tâche).
  List<Course> get courses => List.unmodifiable(_courses);

  DateTime get today => dayOf(_clock());
  DateTime get weekStart => startOfWeek(_clock());
  List<DateTime> get weekDays =>
      List.generate(7, (i) => addDays(weekStart, i), growable: false);
  DateTime get selectedDay => _selectedDay;

  Course? courseById(String id) {
    for (final c in _allCourses) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// Cours présélectionné à l'ajout : le dernier utilisé, sinon le premier.
  String? get defaultCourseId {
    if (_courses.isEmpty) return null;
    final last = _lastCourseId;
    if (last != null && _courses.any((c) => c.id == last)) return last;
    return _courses.first.id;
  }

  bool isInThisWeek(DateTime date) {
    final d = dayOf(date);
    return !d.isBefore(weekStart) && d.isBefore(addDays(weekStart, 7));
  }

  /// Non faite et prévue avant aujourd'hui.
  bool isOverdue(Task t) => !t.isDone && dayOf(t.dueDate).isBefore(today);

  /// Tâches de la semaine en cours (lundi → dimanche), faites ou non.
  List<Task> get weekTasks =>
      _tasks.where((t) => isInThisWeek(t.dueDate)).toList();

  /// Tâches en retard (toutes semaines confondues), les plus anciennes d'abord.
  List<Task> get overdueTasks => _tasks.where(isOverdue).toList();

  int get weekTotal => weekTasks.length;
  int get weekDone => weekTasks.where((t) => t.isDone).length;

  List<Task> tasksOn(DateTime day) =>
      _tasks.where((t) => sameDay(t.dueDate, day)).toList();

  int pendingOn(DateTime day) => tasksOn(day).where((t) => !t.isDone).length;

  /// Tâches d'un cours : semaine en cours + retards.
  List<Task> courseTasks(String courseId) => _tasks
      .where((t) =>
          t.courseId == courseId && (isInThisWeek(t.dueDate) || isOverdue(t)))
      .toList();

  /// Toutes les tâches d'un cours, quelle que soit la date.
  List<Task> allTasksOfCourse(String courseId) =>
      _tasks.where((t) => t.courseId == courseId).toList();

  // ------------------------------------------------------------ statistiques

  int get totalCount => _tasks.length;
  int get doneCount => _tasks.where((t) => t.isDone).length;
  int get overdueCount => _tasks.where(isOverdue).length;

  // ---------------------------------------------------------------- recherche

  /// Tâches correspondant à [query] (titre, notes ou nom du cours, sans tenir
  /// compte des accents ni de la casse), à [filter] et à [courseId].
  List<Task> searchTasks({
    String query = '',
    TaskFilter filter = TaskFilter.all,
    String? courseId,
  }) {
    final q = foldText(query.trim());
    return _tasks.where((t) {
      if (courseId != null && t.courseId != courseId) return false;
      final matchesFilter = switch (filter) {
        TaskFilter.all => true,
        TaskFilter.todo => !t.isDone,
        TaskFilter.done => t.isDone,
        TaskFilter.overdue => isOverdue(t),
      };
      if (!matchesFilter) return false;
      if (q.isEmpty) return true;
      final courseName = courseById(t.courseId)?.name ?? '';
      return foldText('${t.title} ${t.notes} $courseName').contains(q);
    }).toList();
  }

  // ------------------------------------------------------------------ agenda

  DateTime get agendaMonth => _agendaMonth;
  DateTime get agendaDay => _agendaDay;

  void selectAgendaDay(DateTime day) {
    _agendaDay = dayOf(day);
    _agendaMonth = firstOfMonth(day);
    notifyListeners();
  }

  void agendaShiftMonth(int delta) {
    _agendaMonth = addMonths(_agendaMonth, delta);
    notifyListeners();
  }

  void agendaGoToToday() => selectAgendaDay(today);

  /// Message d'erreur à afficher une seule fois (puis effacé).
  String? takeNotice() {
    final n = _notice;
    _notice = null;
    return n;
  }

  // ------------------------------------------------------------- chargement

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      await _readAll();
    } catch (e) {
      _error = 'Impossible de lire la base locale.\n$e';
    } finally {
      _loading = false;
      notifyListeners();
    }
    // La base est la source de vérité : on reprogramme les rappels à chaque
    // démarrage (utile après un redémarrage du téléphone ou une mise à jour).
    if (_error == null) await _syncAllReminders();
  }

  Future<void> _readAll() async {
    final user = await _repo.user();
    final courses = await _repo.courses();
    final tasks = await _repo.tasks();
    final variantName = await _repo.setting(_kVariant);
    final grid = await _repo.setting(_kShowGrid);
    final last = await _repo.setting(_kLastCourse);
    final defaults = await _repo.setting(_kDefaultReminders);

    _user = user;
    _allCourses = courses;
    _courses = user == null
        ? courses
        : courses.where((c) => user.courseIds.contains(c.id)).toList();
    _tasks = List.of(tasks);
    _variant = DeadlineVariant.values.firstWhere(
      (v) => v.name == variantName,
      orElse: () => DeadlineVariant.list,
    );
    _showGrid = grid != '0';
    _lastCourseId = last;
    final mask = int.tryParse(defaults ?? '');
    if (mask != null) _defaultReminders = remindersFromMask(mask);
  }

  /// Relit la base après un échec d'écriture, sans écran de chargement.
  Future<void> _resync() async {
    _notice = "L'enregistrement a échoué. Les données ont été rechargées.";
    try {
      await _readAll();
    } catch (_) {
      // On garde l'état mémoire ; le message ci-dessus suffit.
    }
    notifyListeners();
  }

  Future<void> _write(Future<void> Function() op) async {
    try {
      await op();
    } catch (_) {
      await _resync();
    }
  }

  // ------------------------------------------------------------ préférences

  Future<void> setVariant(DeadlineVariant v) async {
    if (v == _variant) return;
    _variant = v;
    notifyListeners();
    await _write(() => _repo.putSetting(_kVariant, v.name));
  }

  Future<void> setShowGrid(bool value) async {
    if (value == _showGrid) return;
    _showGrid = value;
    notifyListeners();
    await _write(() => _repo.putSetting(_kShowGrid, value ? '1' : '0'));
  }

  Future<void> setDefaultReminders(Set<Reminder> value) async {
    _defaultReminders = Set.of(value);
    notifyListeners();
    await _write(
      () => _repo.putSetting(_kDefaultReminders, '${remindersToMask(value)}'),
    );
  }

  void selectDay(DateTime day) {
    _selectedDay = dayOf(day);
    notifyListeners();
  }

  // ------------------------------------------------------------------ profil

  Future<void> updateProfile({required String name, required String email}) async {
    final current = _user;
    if (current == null) return;
    final updated = current.copyWith(name: name.trim(), email: email.trim());
    _user = updated;
    notifyListeners();
    await _write(() => _repo.updateUser(updated));
  }

  // ------------------------------------------------------------------- cours

  String _newId(String prefix) =>
      '$prefix${_clock().microsecondsSinceEpoch}-${_idSeq++}';

  Future<Course> addCourse({
    required String name,
    required String teacher,
    required int credits,
  }) async {
    final course = Course(
      id: _newId('c'),
      name: name.trim(),
      teacher: teacher.trim(),
      credits: credits,
    );
    _allCourses = [..._allCourses, course]
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    _courses = [..._courses, course]
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    notifyListeners();
    await _write(() => _repo.insertCourse(course, userId: _user?.id));
    return course;
  }

  Future<void> updateCourse(Course course) async {
    _allCourses = [
      for (final c in _allCourses) c.id == course.id ? course : c,
    ];
    _courses = [
      for (final c in _courses) c.id == course.id ? course : c,
    ];
    notifyListeners();
    await _write(() => _repo.updateCourse(course));
    // Le nom du cours figure dans le texte des rappels.
    await _syncAllReminders();
  }

  /// Supprime le cours **et toutes ses tâches** (ainsi que leurs rappels).
  Future<void> deleteCourse(Course course) async {
    final removed = _tasks.where((t) => t.courseId == course.id).toList();
    _tasks.removeWhere((t) => t.courseId == course.id);
    _allCourses = _allCourses.where((c) => c.id != course.id).toList();
    _courses = _courses.where((c) => c.id != course.id).toList();
    notifyListeners();
    await _write(() => _repo.deleteCourse(course.id));
    for (final t in removed) {
      await _clearReminders(t.id);
    }
  }

  // ----------------------------------------------------------------- tâches

  void _sortTasks() {
    _tasks.sort((a, b) {
      final byDate = a.dueDate.compareTo(b.dueDate);
      if (byDate != 0) return byDate;
      return a.title.toLowerCase().compareTo(b.title.toLowerCase());
    });
  }

  Future<Task> addTask({
    required String title,
    required String courseId,
    required DateTime dueDate,
    TaskPriority priority = TaskPriority.normal,
    String notes = '',
    Set<Reminder>? reminders,
  }) async {
    final task = Task(
      id: _newId('t'),
      title: title.trim(),
      courseId: courseId,
      dueDate: dueDate,
      priority: priority,
      notes: notes.trim(),
      reminders: reminders ?? _defaultReminders,
    );
    _tasks.add(task);
    _sortTasks();
    _lastCourseId = courseId;
    notifyListeners();
    await _write(() async {
      await _repo.insertTask(task);
      await _repo.putSetting(_kLastCourse, courseId);
    });
    await _syncReminders(task);
    return task;
  }

  /// Remplace la tâche portant le même `id` (édition complète).
  Future<void> updateTask(Task task) async {
    final index = _tasks.indexWhere((t) => t.id == task.id);
    if (index < 0) return;
    final cleaned = task.copyWith(title: task.title.trim(), notes: task.notes.trim());
    _tasks[index] = cleaned;
    _sortTasks();
    notifyListeners();
    await _write(() => _repo.updateTask(cleaned));
    await _syncReminders(cleaned);
  }

  Future<void> toggleDone(Task task) async {
    final index = _tasks.indexWhere((t) => t.id == task.id);
    if (index < 0) return;
    final updated = _tasks[index].copyWith(isDone: !_tasks[index].isDone);
    _tasks[index] = updated;
    notifyListeners();
    await _write(() => _repo.setTaskDone(updated.id, updated.isDone));
    await _syncReminders(updated); // faite → annule ; décochée → reprogramme
  }

  /// Retire la tâche de l'écran immédiatement (requis par `Dismissible`),
  /// puis la supprime de la base.
  Future<void> deleteTask(Task task) async {
    _tasks.removeWhere((t) => t.id == task.id);
    notifyListeners();
    await _write(() => _repo.deleteTask(task.id));
    await _clearReminders(task.id);
  }

  /// Annule une suppression (bouton « Annuler » de la snackbar).
  Future<void> restoreTask(Task task) async {
    if (_tasks.any((t) => t.id == task.id)) return;
    _tasks.add(task);
    _sortTasks();
    notifyListeners();
    await _write(() => _repo.insertTask(task));
    await _syncReminders(task);
  }

  // ---------------------------------------------------------------- rappels

  List<PlannedReminder> _plan(Task task) => planReminders(
        task,
        courseName: courseById(task.courseId)?.name ?? 'Cours',
        now: _clock(),
      );

  Future<void> _ensurePermission() async {
    if (_permissionAsked) return;
    _permissionAsked = true;
    await _reminders.requestPermission();
  }

  Future<void> _syncReminders(Task task) async {
    try {
      if (task.reminders.isNotEmpty && !task.isDone) await _ensurePermission();
      await _reminders.replaceForTask(task.id, _plan(task));
    } catch (_) {
      // Les notifications ne sont pas critiques : on ne bloque pas l'écran.
    }
  }

  Future<void> _clearReminders(String taskId) async {
    try {
      await _reminders.replaceForTask(taskId, const []);
    } catch (_) {}
  }

  Future<void> _syncAllReminders() async {
    try {
      await _reminders.replaceAll([for (final t in _tasks) ..._plan(t)]);
    } catch (_) {}
  }

  /// Demande l'autorisation (bouton des réglages). `true` si accordée.
  Future<bool> requestNotificationPermission() async {
    try {
      _permissionAsked = true;
      return await _reminders.requestPermission();
    } catch (_) {
      return false;
    }
  }

  Future<void> sendTestNotification() async {
    try {
      await _reminders.showTest();
    } catch (_) {
      _notice = "Impossible d'afficher la notification d'essai.";
      notifyListeners();
    }
  }
}
