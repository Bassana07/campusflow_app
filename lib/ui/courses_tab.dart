import 'package:campusflow_models/campusflow_models.dart';
import 'package:flutter/material.dart';

import '../state/deadlines_controller.dart';
import 'course_detail_screen.dart';
import 'theme.dart';
import 'widgets/load_gate.dart';
import 'widgets/section_header.dart';

/// Onglet « Cours » : liste des cours de l'utilisateur.
/// Le bouton « Nouveau cours » est dans le bouton flottant du shell.
class CoursesTab extends StatelessWidget {
  const CoursesTab({super.key, required this.controller});

  final DeadlinesController controller;

  @override
  Widget build(BuildContext context) {
    return LoadGate(
      controller: controller,
      builder: (context) {
        final courses = controller.courses;
        if (courses.isEmpty) {
          return ListView(
            children: [
              EmptyNote(
                title: 'Aucun cours',
                hint: 'Appuyez sur « Nouveau cours » pour commencer.',
              ),
            ],
          );
        }
        return ListView(
          padding: const EdgeInsets.only(top: 8, bottom: 96),
          children: [
            for (final course in courses)
              _CourseRow(
                key: ValueKey('course-row-${course.id}'),
                controller: controller,
                course: course,
              ),
          ],
        );
      },
    );
  }
}

class _CourseRow extends StatelessWidget {
  const _CourseRow({super.key, required this.controller, required this.course});

  final DeadlinesController controller;
  final Course course;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tasks = controller.allTasksOfCourse(course.id);
    final todo = tasks.where((t) => !t.isDone).length;
    final overdue = tasks.where(controller.isOverdue).length;

    final stats = tasks.isEmpty
        ? 'Aucune tâche'
        : [
            '$todo à faire',
            if (overdue > 0) '$overdue en retard',
          ].join(' · ');
    final teacher = course.teacher.isEmpty ? 'Enseignant non précisé' : course.teacher;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Material(
        color: Wf.paper,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Wf.radius),
          side: const BorderSide(color: Wf.line),
        ),
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => CourseDetailScreen(
                controller: controller,
                courseId: course.id,
              ),
            ),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(course.name, style: theme.textTheme.titleMedium),
                        const SizedBox(height: 2),
                        Text(
                          '$teacher · ${course.credits} crédits',
                          style: theme.textTheme.bodySmall?.copyWith(color: Wf.muted),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          stats,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: overdue > 0 ? Wf.ink : Wf.muted,
                            fontWeight: overdue > 0 ? FontWeight.w700 : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: Wf.muted),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
