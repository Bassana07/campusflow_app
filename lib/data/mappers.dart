import 'package:campusflow_models/campusflow_models.dart';

/// Conversions ligne SQLite <-> modèles.
///
/// On passe par `fromJson` des modèles pour bénéficier de leur validation
/// (une ligne corrompue lève une `FormatException` explicite).

/// Rappels stockés en bitmask : 1 = veille 18 h, 2 = jour J 8 h.
int remindersToMask(Set<Reminder> reminders) {
  var mask = 0;
  for (final r in reminders) {
    mask |= 1 << r.index;
  }
  return mask;
}

Set<Reminder> remindersFromMask(int mask) => {
      for (final r in Reminder.values)
        if (mask & (1 << r.index) != 0) r,
    };

Task taskFromRow(Map<String, Object?> row) {
  final priorityIndex = (row['priority'] as int?) ?? TaskPriority.normal.index;
  return Task.fromJson({
    'id': row['id'],
    'title': row['title'],
    'courseId': row['course_id'],
    'dueDate': row['due_date'],
    'isDone': row['is_done'] == 1,
    'priority': TaskPriority
        .values[priorityIndex.clamp(0, TaskPriority.values.length - 1)].name,
    'notes': row['notes'] ?? '',
    'reminders': [
      for (final r in remindersFromMask((row['reminders'] as int?) ?? 0)) r.name,
    ],
  });
}

Map<String, Object?> taskToRow(Task task) => {
      'id': task.id,
      'title': task.title,
      'course_id': task.courseId,
      'due_date': task.dueDate.toIso8601String(),
      'is_done': task.isDone ? 1 : 0,
      'priority': task.priority.index,
      'notes': task.notes,
      'reminders': remindersToMask(task.reminders),
    };

Course courseFromRow(Map<String, Object?> row) => Course.fromJson({
      'id': row['id'],
      'name': row['name'],
      'teacher': row['teacher'],
      'credits': row['credits'],
    });

Map<String, Object?> courseToRow(Course course) => {
      'id': course.id,
      'name': course.name,
      'teacher': course.teacher,
      'credits': course.credits,
    };
