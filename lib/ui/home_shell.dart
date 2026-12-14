import 'package:flutter/material.dart';

import '../state/deadlines_controller.dart';
import 'agenda_tab.dart';
import 'courses_tab.dart';
import 'deadlines_tab.dart';
import 'profile_tab.dart';
import 'search_screen.dart';
import 'theme.dart';
import 'widgets/app_logo.dart';
import 'widgets/course_form_sheet.dart';
import 'widgets/grid_backdrop.dart';
import 'widgets/task_form_sheet.dart';

/// Coque de l'app : barre du haut (logo + titre), navigation du bas à
/// 4 onglets et bouton d'action flottant propre à chaque onglet.
///
/// Seul l'onglet affiché est construit ; l'état partagé (jour choisi dans
/// l'agenda, variante, etc.) vit dans le [DeadlinesController].
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.controller});

  final DeadlinesController controller;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const _titles = ['Échéances', 'Agenda', 'Cours', 'Moi'];

  int _index = 0;

  void _openSearch(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SearchScreen(controller: widget.controller),
      ),
    );
  }

  Widget _body() {
    final c = widget.controller;
    switch (_index) {
      case 0:
        return DeadlinesTab(controller: c);
      case 1:
        return AgendaTab(controller: c);
      case 2:
        return CoursesTab(controller: c);
      default:
        return ProfileTab(controller: c);
    }
  }

  Widget? _fab(BuildContext context, bool ready) {
    final c = widget.controller;
    if (!ready) return null;
    switch (_index) {
      case 0:
        // La variante B a sa propre barre de saisie en bas.
        if (c.variant == DeadlineVariant.week) return null;
        return FloatingActionButton.extended(
          onPressed: () => showTaskFormSheet(context, c),
          icon: const Icon(Icons.add),
          label: const Text('Ajouter'),
        );
      case 1:
        return FloatingActionButton.extended(
          onPressed: () => showTaskFormSheet(context, c, day: c.agendaDay),
          icon: const Icon(Icons.add),
          label: const Text('Ajouter'),
        );
      case 2:
        return FloatingActionButton.extended(
          onPressed: () => showCourseFormSheet(context, c),
          icon: const Icon(Icons.add),
          label: const Text('Nouveau cours'),
        );
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;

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

        return GridBackdrop(
          visible: controller.showGrid,
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              titleSpacing: 16,
              title: Row(
                children: [
                  const AppLogo(size: 32),
                  const SizedBox(width: 12),
                  Text(_titles[_index]),
                ],
              ),
              actions: [
                if (_index <= 1)
                  IconButton(
                    tooltip: 'Rechercher',
                    icon: const Icon(Icons.search),
                    onPressed: () => _openSearch(context),
                  ),
              ],
            ),
            body: _body(),
            floatingActionButton: _fab(context, ready),
            bottomNavigationBar: DecoratedBox(
              decoration: const BoxDecoration(
                color: Wf.paper,
                border: Border(top: BorderSide(color: Wf.line)),
              ),
              child: NavigationBar(
                selectedIndex: _index,
                onDestinationSelected: (i) => setState(() => _index = i),
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.checklist_outlined),
                    selectedIcon: Icon(Icons.checklist),
                    label: 'Échéances',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.calendar_month_outlined),
                    selectedIcon: Icon(Icons.calendar_month),
                    label: 'Agenda',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.menu_book_outlined),
                    selectedIcon: Icon(Icons.menu_book),
                    label: 'Cours',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.person_outline),
                    selectedIcon: Icon(Icons.person),
                    label: 'Moi',
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
