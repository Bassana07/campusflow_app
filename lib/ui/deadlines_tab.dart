import 'package:flutter/material.dart';

import '../state/deadlines_controller.dart';
import 'variants/course_variant.dart';
import 'variants/list_variant.dart';
import 'variants/week_variant.dart';
import 'widgets/load_gate.dart';

/// Onglet « Échéances » : ce qui est dû cette semaine + ajout rapide.
///
/// Trois variantes de wireframe sont proposées (A, B, C) ; le sélecteur en
/// haut sert à les comparer. Le choix est mémorisé dans SQLite. Une fois la
/// variante retenue, supprimez le sélecteur et les deux autres fichiers de
/// `ui/variants/`.
class DeadlinesTab extends StatelessWidget {
  const DeadlinesTab({super.key, required this.controller});

  final DeadlinesController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<DeadlineVariant>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: DeadlineVariant.list, label: Text('A Liste')),
                ButtonSegment(
                  value: DeadlineVariant.week,
                  label: Text('B Semaine'),
                ),
                ButtonSegment(
                  value: DeadlineVariant.course,
                  label: Text('C Cours'),
                ),
              ],
              selected: {controller.variant},
              onSelectionChanged: (s) => controller.setVariant(s.first),
            ),
          ),
        ),
        Expanded(
          child: LoadGate(
            controller: controller,
            builder: (context) {
              switch (controller.variant) {
                case DeadlineVariant.list:
                  return ListVariant(controller: controller);
                case DeadlineVariant.week:
                  return WeekVariant(controller: controller);
                case DeadlineVariant.course:
                  return CourseVariant(controller: controller);
              }
            },
          ),
        ),
      ],
    );
  }
}
