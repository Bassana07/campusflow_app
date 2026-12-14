import 'package:flutter/material.dart';

import '../../core/dates.dart';
import '../../state/deadlines_controller.dart';
import '../widgets/section_header.dart';
import '../widgets/task_tile.dart';
import '../widgets/week_summary.dart';

/// Variante A : liste unique groupée par jour.
///
/// Le plus direct : on lit de haut en bas ce qui est dû (retards d'abord),
/// et l'ajout se fait avec le bouton flottant (zone du pouce).
class ListVariant extends StatelessWidget {
  const ListVariant({super.key, required this.controller});

  final DeadlinesController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final today = c.today;
    final overdue = c.overdueTasks;
    final children = <Widget>[WeekSummary(controller: c)];
    var shown = 0;

    if (overdue.isNotEmpty) {
      shown += overdue.length;
      children.add(
        SectionHeader(
          label: 'En retard',
          trailing: '${overdue.length}',
          emphasized: true,
        ),
      );
      for (final t in overdue) {
        children.add(
          TaskTile(
            key: ValueKey('tile-${t.id}'),
            task: t,
            controller: c,
            dayText: compactDay(t.dueDate),
          ),
        );
      }
    }

    for (final day in c.weekDays) {
      // Les retards de la semaine sont déjà dans la section « En retard ».
      final items = c.tasksOn(day).where((t) => !c.isOverdue(t)).toList();
      if (items.isEmpty) continue;
      shown += items.length;
      final pending = items.where((t) => !t.isDone).length;
      final (label, caption) = dayHeading(day, today);
      children.add(
        SectionHeader(
          label: label,
          caption: caption,
          trailing: pending == 0 ? 'tout fait' : '$pending à faire',
        ),
      );
      for (final t in items) {
        children.add(
          TaskTile(key: ValueKey('tile-${t.id}'), task: t, controller: c),
        );
      }
    }

    if (shown == 0) {
      children.add(
        const EmptyNote(
          title: 'Aucune échéance cette semaine',
          hint: 'Appuyez sur « Ajouter » pour créer une tâche.',
        ),
      );
    }

    // 96 dp en bas : le bouton flottant ne cache pas la dernière ligne.
    return ListView(
      padding: const EdgeInsets.only(bottom: 96),
      children: children,
    );
  }
}
