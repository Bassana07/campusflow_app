import 'package:campusflow_models/campusflow_models.dart';
import 'package:flutter/material.dart';

import '../core/dates.dart';
import '../state/deadlines_controller.dart';
import 'theme.dart';
import 'widgets/course_form_sheet.dart';
import 'widgets/grid_backdrop.dart';
import 'widgets/section_header.dart';
import 'widgets/task_form_sheet.dart';
import 'widgets/task_tile.dart';

/// Fiche d'un cours : informations, modification, suppression et toutes ses
/// tâches (pas seulement celles de la semaine).
class CourseDetailScreen extends StatelessWidget {
  const CourseDetailScreen({
    super.key,
    required this.controller,
    required this.courseId,
  });

  final DeadlinesController controller;
  final String courseId;

  Future<void> _confirmDelete(BuildContext context, String name, int taskCount) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer ce cours ?'),
        content: Text(
          taskCount == 0
              ? '« $name » sera supprimé.'
              : '« $name » et ses $taskCount tâche${taskCount > 1 ? 's' : ''} '
                  'seront supprimés définitivement.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final course = controller.courseById(courseId);
    if (course == null) return;
    navigator.pop();
    await controller.deleteCourse(course);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(const SnackBar(content: Text('Cours supprimé')));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final course = controller.courseById(courseId);
        final theme = Theme.of(context);
        final List<Task> tasks =
            course == null ? const <Task>[] : controller.allTasksOfCourse(courseId);
        final done = tasks.where((t) => t.isDone).length;

        return GridBackdrop(
          visible: controller.showGrid,
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              title: Text(course?.name ?? 'Cours'),
              actions: [
                if (course != null) ...[
                  IconButton(
                    tooltip: 'Modifier le cours',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () =>
                        showCourseFormSheet(context, controller, course: course),
                  ),
                  IconButton(
                    tooltip: 'Supprimer le cours',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () =>
                        _confirmDelete(context, course.name, tasks.length),
                  ),
                ],
              ],
            ),
            floatingActionButton: course == null
                ? null
                : FloatingActionButton.extended(
                    onPressed: () => showTaskFormSheet(
                      context,
                      controller,
                      courseId: courseId,
                    ),
                    icon: const Icon(Icons.add),
                    label: const Text('Ajouter'),
                  ),
            body: course == null
                ? const SizedBox.shrink()
                : ListView(
                    padding: const EdgeInsets.only(bottom: 96),
                    children: [
                      Container(
                        margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Wf.paper,
                          border: Border.all(color: Wf.line),
                          borderRadius: BorderRadius.circular(Wf.radius),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _InfoLine(
                              icon: Icons.person_outline,
                              text: course.teacher.isEmpty
                                  ? 'Enseignant non précisé'
                                  : course.teacher,
                            ),
                            const SizedBox(height: 8),
                            _InfoLine(
                              icon: Icons.school_outlined,
                              text: '${course.credits} crédits',
                            ),
                            const SizedBox(height: 8),
                            _InfoLine(
                              icon: Icons.checklist,
                              text: tasks.isEmpty
                                  ? 'Aucune tâche'
                                  : '$done faite${done > 1 ? 's' : ''} '
                                      'sur ${tasks.length}',
                            ),
                          ],
                        ),
                      ),
                      SectionHeader(
                        label: 'Tâches',
                        trailing: tasks.isEmpty ? null : '${tasks.length}',
                      ),
                      if (tasks.isEmpty)
                        const EmptyNote(
                          title: 'Aucune tâche pour ce cours',
                          hint: 'Appuyez sur « Ajouter » pour en créer une.',
                        )
                      else
                        for (final t in tasks)
                          TaskTile(
                            key: ValueKey('tile-${t.id}'),
                            task: t,
                            controller: controller,
                            showCourse: false,
                            dayText: compactDay(t.dueDate),
                          ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                        child: Text(
                          'Touchez une tâche pour la modifier, la case pour la '
                          'cocher, glissez vers la gauche pour la supprimer.',
                          style: theme.textTheme.bodySmall?.copyWith(color: Wf.muted),
                        ),
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Wf.muted),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyLarge)),
      ],
    );
  }
}
