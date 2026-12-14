import 'package:flutter/material.dart';

import '../core/dates.dart';
import '../state/deadlines_controller.dart';
import 'theme.dart';
import 'widgets/grid_backdrop.dart';
import 'widgets/section_header.dart';
import 'widgets/task_tile.dart';

/// Recherche dans **toutes** les tâches (pas seulement la semaine) avec
/// filtres d'état et de cours. La recherche ignore accents et majuscules et
/// porte sur le titre, les notes et le nom du cours.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.controller});

  final DeadlinesController controller;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _query = TextEditingController();
  TaskFilter _filter = TaskFilter.all;
  String? _courseId;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  static const _filterLabels = {
    TaskFilter.all: 'Toutes',
    TaskFilter.todo: 'À faire',
    TaskFilter.done: 'Faites',
    TaskFilter.overdue: 'En retard',
  };

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final results = controller.searchTasks(
          query: _query.text,
          filter: _filter,
          courseId: _courseId,
        );
        final courses = controller.courses;

        return GridBackdrop(
          visible: controller.showGrid,
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              title: TextField(
                controller: _query,
                autofocus: true,
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  hintText: 'Titre, notes ou cours…',
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                ),
                onChanged: (_) => setState(() {}),
              ),
              actions: [
                if (_query.text.isNotEmpty)
                  IconButton(
                    tooltip: 'Effacer',
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(_query.clear),
                  ),
              ],
            ),
            body: Column(
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      for (final entry in _filterLabels.entries) ...[
                        ChoiceChip(
                          label: Text(entry.value),
                          selected: _filter == entry.key,
                          onSelected: (_) => setState(() => _filter = entry.key),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                if (courses.isNotEmpty)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        ChoiceChip(
                          label: const Text('Tous les cours'),
                          selected: _courseId == null,
                          onSelected: (_) => setState(() => _courseId = null),
                        ),
                        for (final course in courses) ...[
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: Text(course.name),
                            selected: _courseId == course.id,
                            onSelected: (_) => setState(() => _courseId = course.id),
                          ),
                        ],
                      ],
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      results.length == 1 ? '1 résultat' : '${results.length} résultats',
                      style: theme.textTheme.bodySmall?.copyWith(color: Wf.muted),
                    ),
                  ),
                ),
                Expanded(
                  child: results.isEmpty
                      ? ListView(
                          children: [
                            EmptyNote(
                              title: 'Aucune tâche trouvée',
                              hint: 'Essayez un autre mot ou retirez un filtre.',
                            ),
                          ],
                        )
                      : ListView(
                          padding: const EdgeInsets.only(top: 4, bottom: 24),
                          children: [
                            for (final t in results)
                              TaskTile(
                                key: ValueKey('tile-${t.id}'),
                                task: t,
                                controller: controller,
                                dayText: compactDay(t.dueDate),
                              ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
