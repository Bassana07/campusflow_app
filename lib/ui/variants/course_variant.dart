import 'package:flutter/material.dart';

import '../../core/dates.dart';
import '../../state/deadlines_controller.dart';
import '../theme.dart';
import '../widgets/section_header.dart';
import '../widgets/task_form_sheet.dart';
import '../widgets/task_tile.dart';
import '../widgets/week_summary.dart';

/// Variante C : une carte par cours.
///
/// Pensée pour « qu'est-ce que je dois à ce prof ? ». Chaque carte a son
/// propre bouton « + » : le cours est déjà choisi, il reste à écrire le
/// titre et valider (2 appuis). Le bouton flottant global reste disponible.
class CourseVariant extends StatelessWidget {
  const CourseVariant({super.key, required this.controller});

  final DeadlinesController controller;

  @override
  Widget build(BuildContext context) {
    final courses = controller.courses;
    return ListView(
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        WeekSummary(controller: controller),
        if (courses.isEmpty)
          const EmptyNote(
            title: 'Aucun cours',
            hint: 'Ajoutez vos cours dans l’onglet « Cours ».',
          ),
        for (final course in courses)
          _CourseCard(
            key: ValueKey('course-${course.id}'),
            controller: controller,
            courseId: course.id,
          ),
      ],
    );
  }
}

class _CourseCard extends StatelessWidget {
  const _CourseCard({
    super.key,
    required this.controller,
    required this.courseId,
  });

  final DeadlinesController controller;
  final String courseId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final course = controller.courseById(courseId);
    if (course == null) return const SizedBox.shrink();

    final tasks = controller.courseTasks(courseId);
    final done = tasks.where((t) => t.isDone).length;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      decoration: BoxDecoration(
        color: Wf.paper,
        border: Border.all(color: Wf.line),
        borderRadius: BorderRadius.circular(Wf.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(course.name, style: theme.textTheme.titleMedium),
                      Text(
                        '${course.teacher} · ${course.credits} crédits'
                        '${tasks.isEmpty ? '' : ' · $done/${tasks.length} faites'}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Wf.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton.outlined(
                  tooltip: 'Ajouter une tâche pour ${course.name}',
                  icon: const Icon(Icons.add),
                  onPressed: () => showTaskFormSheet(
                    context,
                    controller,
                    courseId: course.id,
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
          if (tasks.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Rien à rendre cette semaine.',
                style: theme.textTheme.bodyMedium?.copyWith(color: Wf.muted),
              ),
            )
          else
            for (var i = 0; i < tasks.length; i++) ...[
              if (i > 0) const Divider(indent: 16),
              TaskTile(
                key: ValueKey('tile-${tasks[i].id}'),
                task: tasks[i],
                controller: controller,
                showCourse: false,
                framed: false,
                dayText: controller.isOverdue(tasks[i])
                    ? 'En retard · ${compactDay(tasks[i].dueDate)}'
                    : compactDay(tasks[i].dueDate),
              ),
            ],
        ],
      ),
    );
  }
}
