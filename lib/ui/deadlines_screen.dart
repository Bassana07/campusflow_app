import 'package:flutter/material.dart';

import '../state/deadlines_controller.dart';
import 'variants/course_variant.dart';
import 'variants/list_variant.dart';
import 'variants/week_variant.dart';
import 'widgets/add_task_sheet.dart';
import 'widgets/grid_backdrop.dart';

/// Écran « Échéances » : ce qui est dû cette semaine + ajout rapide.
///
/// Trois variantes de wireframe sont proposées (A, B, C) ; le sélecteur en
/// haut sert à les comparer. Le choix est mémorisé dans SQLite. Une fois la
/// variante retenue, supprimez le sélecteur et les deux autres fichiers de
/// `ui/variants/`.
class DeadlinesScreen extends StatelessWidget {
  const DeadlinesScreen({super.key, required this.controller});

  final DeadlinesController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final notice = controller.takeNotice();
        if (notice != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(notice)),
            );
          });
        }

        final ready = !controller.loading && controller.error == null;
        // La variante B a sa propre barre de saisie : pas de bouton flottant.
        final showFab = ready && controller.variant != DeadlineVariant.week;

        return GridBackdrop(
          visible: controller.showGrid,
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              title: const Text('Échéances'),
              actions: [
                IconButton(
                  tooltip: 'Afficher la grille',
                  isSelected: controller.showGrid,
                  icon: const Icon(Icons.grid_4x4),
                  onPressed: () => controller.setShowGrid(!controller.showGrid),
                ),
              ],
            ),
            floatingActionButton: showFab
                ? FloatingActionButton.extended(
                    onPressed: () => showAddTaskSheet(context, controller),
                    icon: const Icon(Icons.add),
                    label: const Text('Ajouter'),
                  )
                : null,
            body: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<DeadlineVariant>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: DeadlineVariant.list,
                          label: Text('A Liste'),
                        ),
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
                Expanded(child: _content()),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _content() {
    if (controller.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    final error = controller.error;
    if (error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(error, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: controller.load,
                child: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      );
    }
    switch (controller.variant) {
      case DeadlineVariant.list:
        return ListVariant(controller: controller);
      case DeadlineVariant.week:
        return WeekVariant(controller: controller);
      case DeadlineVariant.course:
        return CourseVariant(controller: controller);
    }
  }
}
