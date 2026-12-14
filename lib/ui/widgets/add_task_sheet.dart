import 'package:flutter/material.dart';

import '../../core/dates.dart';
import '../../state/deadlines_controller.dart';
import '../theme.dart';

/// Ouvre la feuille d'ajout rapide.
///
/// Parcours le plus court (2 appuis) :
///   1. « Ajouter » (le clavier s'ouvre tout seul)
///   2. saisir le titre, puis « Ajouter » (ou « OK » au clavier)
/// Cours (dernier utilisé) et jour (aujourd'hui) sont déjà choisis ;
/// les modifier ajoute un appui seulement si nécessaire.
Future<void> showAddTaskSheet(
  BuildContext context,
  DeadlinesController controller, {
  String? courseId,
  DateTime? day,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => AddTaskSheet(
      controller: controller,
      initialCourseId: courseId,
      initialDay: day,
    ),
  );
}

class AddTaskSheet extends StatefulWidget {
  const AddTaskSheet({
    super.key,
    required this.controller,
    this.initialCourseId,
    this.initialDay,
  });

  final DeadlinesController controller;
  final String? initialCourseId;
  final DateTime? initialDay;

  @override
  State<AddTaskSheet> createState() => _AddTaskSheetState();
}

class _AddTaskSheetState extends State<AddTaskSheet> {
  final _title = TextEditingController();
  late String? _courseId =
      widget.initialCourseId ?? widget.controller.defaultCourseId;
  late DateTime _day = dayOf(widget.initialDay ?? widget.controller.today);
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = widget.controller.today;
    final picked = await showDatePicker(
      context: context,
      initialDate: _day.isBefore(today) ? today : _day,
      firstDate: today,
      lastDate: addDays(today, 730),
      helpText: 'Échéance',
    );
    if (picked != null && mounted) {
      setState(() => _day = dayOf(picked));
    }
  }

  Future<void> _submit() async {
    final title = _title.text.trim();
    final courseId = _courseId;
    if (title.isEmpty || courseId == null || _saving) return;
    setState(() => _saving = true);

    final controller = widget.controller;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final day = _day;

    final task = await controller.addTask(
      title: title,
      courseId: courseId,
      dueDate: endOfDay(day),
    );
    if (mounted) navigator.pop();

    final when = dayLabel(day, controller.today).toLowerCase();
    final outside = controller.isInThisWeek(day) ? '' : ' (hors de cette semaine)';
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

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Nouvelle tâche', style: theme.textTheme.titleMedium),
            const SizedBox(height: 16),
            if (courses.isEmpty)
              Text(
                'Aucun cours disponible : ajoutez d’abord un cours.',
                style: theme.textTheme.bodyMedium?.copyWith(color: Wf.muted),
              )
            else ...[
              TextField(
                controller: _title,
                autofocus: true,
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
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed:
                      _title.text.trim().isEmpty || _saving ? null : _submit,
                  child: const Text('Ajouter'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
