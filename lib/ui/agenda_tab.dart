import 'package:flutter/material.dart';

import '../core/dates.dart';
import '../state/deadlines_controller.dart';
import 'theme.dart';
import 'widgets/load_gate.dart';
import 'widgets/section_header.dart';
import 'widgets/task_tile.dart';

/// Onglet « Agenda » : calendrier du mois + tâches du jour sélectionné.
class AgendaTab extends StatelessWidget {
  const AgendaTab({super.key, required this.controller});

  final DeadlinesController controller;

  @override
  Widget build(BuildContext context) {
    return LoadGate(
      controller: controller,
      builder: (context) {
        final c = controller;
        final today = c.today;
        final month = c.agendaMonth;
        final day = c.agendaDay;
        final days = monthGridDays(month);
        final items = c.tasksOn(day);
        final pending = items.where((t) => !t.isDone).length;
        final (label, caption) = dayHeading(day, today);

        return ListView(
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            _MonthHeader(controller: c),
            // Initiales des jours.
            Row(
              children: [
                for (final d in c.weekDays)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        weekdayInitial(d),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: Wf.muted,
                            ),
                      ),
                    ),
                  ),
              ],
            ),
            // Grille : 6 semaines × 7 jours, cases de 48 dp de haut.
            DecoratedBox(
              decoration: const BoxDecoration(
                border: Border.symmetric(horizontal: BorderSide(color: Wf.line)),
              ),
              child: Column(
                children: [
                  for (var week = 0; week < 6; week++)
                    Row(
                      children: [
                        for (var i = 0; i < 7; i++)
                          Expanded(
                            child: _DayCell(
                              day: days[week * 7 + i],
                              month: month,
                              controller: c,
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
            SectionHeader(
              label: label,
              caption: caption,
              trailing: items.isEmpty
                  ? null
                  : pending == 0
                      ? 'tout fait'
                      : '$pending à faire',
            ),
            if (items.isEmpty)
              const EmptyNote(
                title: 'Rien de prévu ce jour-là',
                hint: 'Appuyez sur « Ajouter » pour créer une tâche.',
              )
            else
              for (final t in items)
                TaskTile(key: ValueKey('tile-${t.id}'), task: t, controller: c),
          ],
        );
      },
    );
  }
}

class _MonthHeader extends StatelessWidget {
  const _MonthHeader({required this.controller});

  final DeadlinesController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 0),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Mois précédent',
            icon: const Icon(Icons.chevron_left),
            onPressed: () => controller.agendaShiftMonth(-1),
          ),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                monthTitle(controller.agendaMonth),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
            ),
          ),
          TextButton(
            onPressed: controller.agendaGoToToday,
            child: const Text("Aujourd'hui"),
          ),
          IconButton(
            tooltip: 'Mois suivant',
            icon: const Icon(Icons.chevron_right),
            onPressed: () => controller.agendaShiftMonth(1),
          ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.month,
    required this.controller,
  });

  final DateTime day;
  final DateTime month;
  final DeadlinesController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final inMonth = day.month == month.month;
    final selected = sameDay(day, controller.agendaDay);
    final isToday = sameDay(day, controller.today);
    final pending = controller.pendingOn(day);

    final fg = selected ? Colors.white : (inMonth ? Wf.ink : Wf.muted);

    return Semantics(
      button: true,
      selected: selected,
      excludeSemantics: true,
      label: '${longDate(day)}, '
          '${pending == 0 ? 'rien à faire' : '$pending à faire'}',
      onTap: () => controller.selectAgendaDay(day),
      child: InkWell(
        onTap: () => controller.selectAgendaDay(day),
        child: Container(
          height: 52,
          decoration: BoxDecoration(
            color: selected ? Wf.accent : Wf.paper,
            border: Border.all(
              color: isToday && !selected ? Wf.accent : Wf.gridMajor,
              width: isToday && !selected ? 2 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${day.day}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: fg,
                  fontWeight: isToday ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
              const SizedBox(height: 2),
              // Pastille : au moins une tâche à faire ce jour-là.
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: pending > 0
                      ? (selected ? Colors.white : Wf.accent)
                      : Colors.transparent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
