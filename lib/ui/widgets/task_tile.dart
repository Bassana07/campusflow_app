import 'package:campusflow_models/campusflow_models.dart';
import 'package:flutter/material.dart';

import '../../core/dates.dart';
import '../../state/deadlines_controller.dart';
import '../theme.dart';
import 'task_form_sheet.dart';

/// Une ligne de tâche.
///
/// - Toucher la **case** coche / décoche la tâche.
/// - Toucher le **reste de la ligne** ouvre la fiche pour la modifier.
/// - Glisser vers la gauche supprime, avec « Annuler » dans la snackbar.
///
/// Toute la ligne fait au moins 56 dp de haut (cible ≥ 48 dp).
class TaskTile extends StatelessWidget {
  const TaskTile({
    super.key,
    required this.task,
    required this.controller,
    this.showCourse = true,
    this.dayText,
    this.framed = true,
  });

  final Task task;
  final DeadlinesController controller;

  /// Affiche le nom du cours dans le sous-titre.
  final bool showCourse;

  /// Jour à afficher dans le sous-titre (utile hors d'un en-tête de jour).
  final String? dayText;

  /// `true` : cadre autonome (marges + bordure). `false` : ligne à plat,
  /// pour l'intégrer dans une carte.
  final bool framed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final done = task.isDone;
    final courseName =
        controller.courseById(task.courseId)?.name ?? 'Cours inconnu';

    final subtitle = [
      if (showCourse) courseName,
      if (dayText != null) dayText!,
      timeLabel(task.dueDate),
    ].join(' · ');

    final row = InkWell(
      onTap: () => showTaskFormSheet(context, controller, task: task),
      borderRadius: BorderRadius.circular(Wf.radius),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Row(
            children: [
              Checkbox(
                value: done,
                onChanged: (_) => controller.toggleDone(task),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      task.title,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: done ? Wf.muted : Wf.ink,
                        decoration: done ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(color: Wf.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (task.priority == TaskPriority.high)
                const Padding(
                  padding: EdgeInsets.only(right: 4),
                  child: Icon(
                    Icons.flag,
                    size: 20,
                    color: Wf.accent,
                    semanticLabel: 'Priorité haute',
                  ),
                ),
              if (task.notes.isNotEmpty)
                const Padding(
                  padding: EdgeInsets.only(right: 4),
                  child: Icon(
                    Icons.notes,
                    size: 20,
                    color: Wf.muted,
                    semanticLabel: 'Avec des notes',
                  ),
                ),
              if (task.reminders.isNotEmpty && !done)
                const Padding(
                  padding: EdgeInsets.only(right: 4),
                  child: Icon(
                    Icons.notifications_none,
                    size: 20,
                    color: Wf.muted,
                    semanticLabel: 'Avec rappel',
                  ),
                ),
              const SizedBox(width: 8),
            ],
          ),
        ),
      ),
    );

    // Material opaque : le ripple de l'InkWell reste visible au-dessus du fond.
    final framedRow = framed
        ? Material(
            color: Wf.paper,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(Wf.radius),
              side: const BorderSide(color: Wf.line),
            ),
            child: row,
          )
        : Material(color: Wf.paper, child: row);

    final dismissible = Dismissible(
      key: ValueKey('dismiss-${task.id}'),
      direction: DismissDirection.endToStart,
      background: const _DeleteBackground(),
      secondaryBackground: const _DeleteBackground(),
      onDismissed: (_) {
        controller.deleteTask(task);
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          SnackBar(
            content: const Text('Tâche supprimée'),
            action: SnackBarAction(
              label: 'Annuler',
              onPressed: () => controller.restoreTask(task),
            ),
          ),
        );
      },
      child: framedRow,
    );

    if (!framed) return dismissible;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: dismissible,
    );
  }
}

class _DeleteBackground extends StatelessWidget {
  const _DeleteBackground();

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 16),
      color: Wf.fill,
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Supprimer', style: TextStyle(color: Wf.ink)),
          SizedBox(width: 8),
          Icon(Icons.delete_outline, color: Wf.ink),
        ],
      ),
    );
  }
}
