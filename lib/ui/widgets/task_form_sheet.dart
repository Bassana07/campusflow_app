import 'package:campusflow_models/campusflow_models.dart';
import 'package:flutter/material.dart';

import '../../core/dates.dart';
import '../../state/deadlines_controller.dart';
import '../theme.dart';

/// Ouvre la feuille de création (ou de modification si [task] est donnée).
///
/// Parcours le plus court pour créer (2 appuis) :
///   1. « Ajouter » (le clavier s'ouvre tout seul)
///   2. saisir le titre, puis « Ajouter » (ou « OK » au clavier)
/// Cours (dernier utilisé), jour (aujourd'hui) et rappels par défaut sont déjà
/// choisis ; « Plus d'options » donne l'heure, la priorité, les rappels et les
/// notes sans alourdir le cas courant.
Future<void> showTaskFormSheet(
  BuildContext context,
  DeadlinesController controller, {
  Task? task,
  String? courseId,
  DateTime? day,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => TaskFormSheet(
      controller: controller,
      task: task,
      initialCourseId: courseId,
      initialDay: day,
    ),
  );
}

class TaskFormSheet extends StatefulWidget {
  const TaskFormSheet({
    super.key,
    required this.controller,
    this.task,
    this.initialCourseId,
    this.initialDay,
  });

  final DeadlinesController controller;

  /// Tâche à modifier ; `null` pour une création.
  final Task? task;
  final String? initialCourseId;
  final DateTime? initialDay;

  @override
  State<TaskFormSheet> createState() => _TaskFormSheetState();
}

class _TaskFormSheetState extends State<TaskFormSheet> {
  late final TextEditingController _title =
      TextEditingController(text: widget.task?.title ?? '');
  late final TextEditingController _notes =
      TextEditingController(text: widget.task?.notes ?? '');
  late String? _courseId = widget.task?.courseId ??
      widget.initialCourseId ??
      widget.controller.defaultCourseId;
  late DateTime _day = dayOf(
    widget.task?.dueDate ?? widget.initialDay ?? widget.controller.today,
  );
  late TimeOfDay _time = TimeOfDay(
    hour: widget.task?.dueDate.hour ?? 23,
    minute: widget.task?.dueDate.minute ?? 59,
  );
  late TaskPriority _priority = widget.task?.priority ?? TaskPriority.normal;
  late Set<Reminder> _reminders =
      Set.of(widget.task?.reminders ?? widget.controller.defaultReminders);
  late bool _expanded = widget.task != null;
  bool _saving = false;

  bool get _editing => widget.task != null;

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  DateTime get _due =>
      DateTime(_day.year, _day.month, _day.day, _time.hour, _time.minute);

  Future<void> _pickDate() async {
    final today = widget.controller.today;
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: _day.isBefore(today) ? _day : today,
      lastDate: addDays(today, 730),
      helpText: 'Échéance',
    );
    if (picked != null && mounted) {
      setState(() => _day = dayOf(picked));
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
      helpText: 'Heure limite',
    );
    if (picked != null && mounted) {
      setState(() => _time = picked);
    }
  }

  String _reminderSummary() {
    if (_reminders.isEmpty) return 'Aucun rappel';
    final parts = [
      if (_reminders.contains(Reminder.dayBefore)) 'veille 18h',
      if (_reminders.contains(Reminder.dayOf)) 'jour J 8h',
    ];
    return 'Rappel${parts.length > 1 ? 's' : ''} : ${parts.join(', ')}';
  }

  Future<void> _submit() async {
    final title = _title.text.trim();
    final courseId = _courseId;
    if (title.isEmpty || courseId == null || _saving) return;
    setState(() => _saving = true);

    final controller = widget.controller;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final existing = widget.task;

    if (existing != null) {
      await controller.updateTask(
        existing.copyWith(
          title: title,
          courseId: courseId,
          dueDate: _due,
          priority: _priority,
          notes: _notes.text,
          reminders: Set.of(_reminders),
        ),
      );
      if (mounted) navigator.pop();
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(const SnackBar(content: Text('Tâche modifiée')));
      return;
    }

    final task = await controller.addTask(
      title: title,
      courseId: courseId,
      dueDate: _due,
      priority: _priority,
      notes: _notes.text,
      reminders: Set.of(_reminders),
    );
    if (mounted) navigator.pop();

    final when = dayLabel(_day, controller.today).toLowerCase();
    final outside =
        controller.isInThisWeek(_day) ? '' : ' (hors de cette semaine)';
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Ajoutée pour $when$outside'),
        action: SnackBarAction(
          label: 'Annuler',
          onPressed: () => controller.deleteTask(task),
        ),
      ),
    );
  }

  Future<void> _delete() async {
    final task = widget.task;
    if (task == null) return;
    final controller = widget.controller;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    navigator.pop();
    await controller.deleteTask(task);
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
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = widget.controller;
    final today = controller.today;
    final tomorrow = addDays(today, 1);
    final isToday = sameDay(_day, today);
    final isTomorrow = sameDay(_day, tomorrow);
    final isOther = !isToday && !isTomorrow;
    final courses = controller.courses;
    final canSubmit = _title.text.trim().isNotEmpty && !_saving;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _editing ? 'Modifier la tâche' : 'Nouvelle tâche',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            if (courses.isEmpty && !_editing)
              Text(
                'Aucun cours : ajoutez-en un dans l’onglet « Cours » '
                'avant de créer une tâche.',
                style: theme.textTheme.bodyMedium?.copyWith(color: Wf.muted),
              )
            else ...[
              TextField(
                controller: _title,
                autofocus: !_editing,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Titre',
                  hintText: 'Ex. Rendre le TP Dart',
                ),
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 16),
              Text('Pour quand ?', style: theme.textTheme.labelLarge),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text("Aujourd'hui"),
                    selected: isToday,
                    onSelected: (_) => setState(() => _day = today),
                  ),
                  ChoiceChip(
                    label: const Text('Demain'),
                    selected: isTomorrow,
                    onSelected: (_) => setState(() => _day = tomorrow),
                  ),
                  ChoiceChip(
                    avatar: const Icon(Icons.event, size: 18),
                    label: Text(isOther ? compactDay(_day) : 'Autre date'),
                    selected: isOther,
                    onSelected: (_) => _pickDate(),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text('Cours', style: theme.textTheme.labelLarge),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                children: [
                  for (final course in courses)
                    ChoiceChip(
                      label: Text(course.name),
                      selected: course.id == _courseId,
                      onSelected: (_) => setState(() => _courseId = course.id),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  TextButton.icon(
                    onPressed: () => setState(() => _expanded = !_expanded),
                    icon: Icon(_expanded ? Icons.expand_less : Icons.expand_more),
                    label: Text(_expanded ? "Moins d'options" : "Plus d'options"),
                  ),
                  if (!_expanded)
                    Expanded(
                      child: Text(
                        _reminderSummary(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: theme.textTheme.bodySmall?.copyWith(color: Wf.muted),
                      ),
                    ),
                ],
              ),
              if (_expanded) ..._advancedOptions(theme),
              const SizedBox(height: 8),
              if (_editing)
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _delete,
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Supprimer'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        onPressed: canSubmit ? _submit : null,
                        child: const Text('Enregistrer'),
                      ),
                    ),
                  ],
                )
              else
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: canSubmit ? _submit : null,
                    child: const Text('Ajouter'),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _advancedOptions(ThemeData theme) {
    return [
      const SizedBox(height: 8),
      Text('Heure limite', style: theme.textTheme.labelLarge),
      const SizedBox(height: 4),
      OutlinedButton.icon(
        onPressed: _pickTime,
        icon: const Icon(Icons.schedule),
        label: Text(timeLabel(_due)),
      ),
      const SizedBox(height: 16),
      Text('Priorité', style: theme.textTheme.labelLarge),
      const SizedBox(height: 4),
      SizedBox(
        width: double.infinity,
        child: SegmentedButton<TaskPriority>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: TaskPriority.low, label: Text('Basse')),
            ButtonSegment(value: TaskPriority.normal, label: Text('Normale')),
            ButtonSegment(value: TaskPriority.high, label: Text('Haute')),
          ],
          selected: {_priority},
          onSelectionChanged: (s) => setState(() => _priority = s.first),
        ),
      ),
      const SizedBox(height: 16),
      Text('Rappels', style: theme.textTheme.labelLarge),
      const SizedBox(height: 4),
      Wrap(
        spacing: 8,
        children: [
          FilterChip(
            label: const Text('La veille à 18h'),
            selected: _reminders.contains(Reminder.dayBefore),
            onSelected: (v) => setState(() => _toggleReminder(Reminder.dayBefore, v)),
          ),
          FilterChip(
            label: const Text('Le jour même à 8h'),
            selected: _reminders.contains(Reminder.dayOf),
            onSelected: (v) => setState(() => _toggleReminder(Reminder.dayOf, v)),
          ),
        ],
      ),
      const SizedBox(height: 16),
      TextField(
        controller: _notes,
        minLines: 2,
        maxLines: 4,
        keyboardType: TextInputType.multiline,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          labelText: 'Notes',
          hintText: 'Consignes, lien, matériel à apporter…',
          alignLabelWithHint: true,
        ),
      ),
    ];
  }

  void _toggleReminder(Reminder reminder, bool on) {
    if (on) {
      _reminders.add(reminder);
    } else {
      _reminders.remove(reminder);
    }
  }
}
