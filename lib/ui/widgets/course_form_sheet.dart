import 'package:campusflow_models/campusflow_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../state/deadlines_controller.dart';

/// Ouvre la feuille de création (ou de modification si [course] est donnée).
Future<void> showCourseFormSheet(
  BuildContext context,
  DeadlinesController controller, {
  Course? course,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => CourseFormSheet(controller: controller, course: course),
  );
}

class CourseFormSheet extends StatefulWidget {
  const CourseFormSheet({super.key, required this.controller, this.course});

  final DeadlinesController controller;

  /// Cours à modifier ; `null` pour une création.
  final Course? course;

  @override
  State<CourseFormSheet> createState() => _CourseFormSheetState();
}

class _CourseFormSheetState extends State<CourseFormSheet> {
  late final TextEditingController _name =
      TextEditingController(text: widget.course?.name ?? '');
  late final TextEditingController _teacher =
      TextEditingController(text: widget.course?.teacher ?? '');
  late final TextEditingController _credits =
      TextEditingController(text: '${widget.course?.credits ?? 3}');
  bool _saving = false;

  bool get _editing => widget.course != null;

  @override
  void dispose() {
    _name.dispose();
    _teacher.dispose();
    _credits.dispose();
    super.dispose();
  }

  int? get _creditsValue {
    final value = int.tryParse(_credits.text.trim());
    if (value == null || value < 0 || value > 60) return null;
    return value;
  }

  bool get _valid => _name.text.trim().isNotEmpty && _creditsValue != null;

  Future<void> _submit() async {
    final credits = _creditsValue;
    if (!_valid || credits == null || _saving) return;
    setState(() => _saving = true);

    final controller = widget.controller;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final existing = widget.course;

    if (existing != null) {
      await controller.updateCourse(
        existing.copyWith(
          name: _name.text.trim(),
          teacher: _teacher.text.trim(),
          credits: credits,
        ),
      );
    } else {
      await controller.addCourse(
        name: _name.text,
        teacher: _teacher.text,
        credits: credits,
      );
    }
    if (mounted) navigator.pop();
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(content: Text(_editing ? 'Cours modifié' : 'Cours ajouté')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final creditsText = _credits.text.trim();
    final creditsInvalid = creditsText.isNotEmpty && _creditsValue == null;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _editing ? 'Modifier le cours' : 'Nouveau cours',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _name,
              autofocus: !_editing,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Nom du cours',
                hintText: 'Ex. Réseaux informatiques',
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _teacher,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Enseignant (facultatif)',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _credits,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: 'Crédits',
                helperText: 'Entre 0 et 60',
                errorText: creditsInvalid ? 'Entrez un nombre entre 0 et 60' : null,
              ),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _valid && !_saving ? _submit : null,
                child: Text(_editing ? 'Enregistrer' : 'Ajouter le cours'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
