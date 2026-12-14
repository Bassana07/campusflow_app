import 'package:campusflow_models/campusflow_models.dart';
import 'package:flutter/material.dart';

import '../../core/dates.dart';
import '../../state/deadlines_controller.dart';
import '../theme.dart';
import '../widgets/section_header.dart';
import '../widgets/task_tile.dart';

/// Variante B : bande des 7 jours + saisie rapide en bas.
///
/// La bande donne la charge de la semaine d'un coup d'œil (nombre de tâches
/// restantes par jour). La barre de saisie, collée en bas, ajoute une tâche
/// au jour sélectionné : toucher le champ, écrire, valider = 2 appuis.
class WeekVariant extends StatelessWidget {
  const WeekVariant({super.key, required this.controller});

  final DeadlinesController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final today = c.today;
    final day = c.selectedDay;
    final isToday = sameDay(day, today);
    final overdue = isToday ? c.overdueTasks : const <Task>[];
    final items = c.tasksOn(day);
    final pending = items.where((t) => !t.isDone).length;
    final (label, caption) = dayHeading(day, today);

    final children = <Widget>[];
    if (overdue.isNotEmpty) {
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
    children.add(
      SectionHeader(
        label: label,
        caption: caption,
        trailing: items.isEmpty
            ? null
            : pending == 0
                ? 'tout fait'
                : '$pending à faire',
      ),
    );
    if (items.isEmpty) {
      children.add(
        const EmptyNote(
          title: 'Rien de prévu ce jour-là',
          hint: 'Écrivez une tâche dans la barre en bas.',
        ),
      );
    } else {
      for (final t in items) {
        children.add(
          TaskTile(key: ValueKey('tile-${t.id}'), task: t, controller: c),
        );
      }
    }

    return Column(
      children: [
        _WeekStrip(controller: c),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 8),
            children: children,
          ),
        ),
        _QuickAddBar(controller: c),
      ],
    );
  }
}

/// Les 7 jours de la semaine, pleine largeur : 360 dp / 7 ≈ 51 dp par case
/// (≥ 48 dp).
class _WeekStrip extends StatelessWidget {
  const _WeekStrip({required this.controller});

  final DeadlinesController controller;

  @override
  Widget build(BuildContext context) {
    final days = controller.weekDays;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Wf.paper,
        border: Border.symmetric(horizontal: BorderSide(color: Wf.line)),
      ),
      child: Row(
        children: [
          for (var i = 0; i < days.length; i++)
            Expanded(
              child: _DayCell(
                day: days[i],
                controller: controller,
                showDivider: i < days.length - 1,
              ),
            ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.controller,
    required this.showDivider,
  });

  final DateTime day;
  final DeadlinesController controller;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selected = sameDay(day, controller.selectedDay);
    final isToday = sameDay(day, controller.today);
    final pending = controller.pendingOn(day);
    final fg = selected ? Colors.white : Wf.ink;
    final subFg = selected ? Colors.white : Wf.muted;

    return Semantics(
      button: true,
      selected: selected,
      excludeSemantics: true,
      label: '${weekdayName(day)} ${day.day}, '
          '${pending == 0 ? 'rien à faire' : '$pending à faire'}',
      onTap: () => controller.selectDay(day),
      child: InkWell(
        onTap: () => controller.selectDay(day),
        child: Container(
          height: 80,
          decoration: BoxDecoration(
            color: selected ? Wf.accent : Wf.paper,
            border: showDivider
                ? const Border(right: BorderSide(color: Wf.gridMajor))
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                weekdayInitial(day),
                style: theme.textTheme.labelMedium?.copyWith(color: subFg),
              ),
              const SizedBox(height: 4),
              Text(
                '${day.day}',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w700,
                ),
              ),
              // Repère « aujourd'hui » : petit trait sous le numéro.
              Container(
                height: 3,
                width: 16,
                margin: const EdgeInsets.symmetric(vertical: 2),
                color: isToday
                    ? (selected ? Colors.white : Wf.accent)
                    : Colors.transparent,
              ),
              Text(
                pending == 0 ? '–' : '$pending',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: subFg,
                  fontWeight: pending == 0 ? FontWeight.w400 : FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickAddBar extends StatefulWidget {
  const _QuickAddBar({required this.controller});

  final DeadlinesController controller;

  @override
  State<_QuickAddBar> createState() => _QuickAddBarState();
}

class _QuickAddBarState extends State<_QuickAddBar> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  String? _courseId;

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  String? get _effectiveCourseId {
    final id = _courseId;
    if (id != null && widget.controller.courseById(id) != null) return id;
    return widget.controller.defaultCourseId;
  }

  Future<void> _submit() async {
    final title = _text.text.trim();
    final courseId = _effectiveCourseId;
    if (title.isEmpty || courseId == null) return;
    _text.clear();
    _focus.requestFocus(); // on peut enchaîner plusieurs ajouts
    await widget.controller.addTask(
      title: title,
      courseId: courseId,
      dueDate: endOfDay(widget.controller.selectedDay),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = widget.controller;
    final courses = controller.courses;
    final course = _effectiveCourseId == null
        ? null
        : controller.courseById(_effectiveCourseId!);
    final (dayText, _) = dayHeading(controller.selectedDay, controller.today);

    return Material(
      color: Wf.paper,
      shape: const Border(top: BorderSide(color: Wf.line)),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: courses.isEmpty
              ? const SizedBox(
                  height: Wf.target,
                  child: Center(child: Text('Aucun cours disponible')),
                )
              : Row(
                  children: [
                    PopupMenuButton<String>(
                      tooltip: 'Choisir le cours',
                      onSelected: (id) => setState(() => _courseId = id),
                      itemBuilder: (_) => [
                        for (final c in courses)
                          PopupMenuItem<String>(value: c.id, child: Text(c.name)),
                      ],
                      child: Container(
                        constraints: const BoxConstraints(
                          minWidth: Wf.target,
                          minHeight: Wf.target,
                          maxWidth: 104,
                        ),
                        padding: const EdgeInsets.only(left: 8),
                        decoration: BoxDecoration(
                          border: Border.all(color: Wf.line),
                          borderRadius: BorderRadius.circular(Wf.radius),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                course?.name ?? 'Cours',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelLarge,
                              ),
                            ),
                            const Icon(Icons.arrow_drop_down),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _text,
                        focusNode: _focus,
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.send,
                        decoration: InputDecoration(
                          hintText: 'Tâche pour ${dayText.toLowerCase()}',
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 14,
                          ),
                        ),
                        onChanged: (_) => setState(() {}),
                        onSubmitted: (_) => _submit(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      tooltip: 'Ajouter la tâche',
                      onPressed: _text.text.trim().isEmpty ? null : _submit,
                      icon: const Icon(Icons.arrow_upward),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
