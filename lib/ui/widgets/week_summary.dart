import 'package:flutter/material.dart';

import '../../core/dates.dart';
import '../../state/deadlines_controller.dart';
import '../theme.dart';

/// Bandeau « Cette semaine » : combien reste-t-il à faire, et la progression.
class WeekSummary extends StatelessWidget {
  const WeekSummary({super.key, required this.controller});

  final DeadlinesController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = controller.weekTotal;
    final done = controller.weekDone;
    final remaining = total - done;

    final headline = total == 0
        ? 'Rien de prévu'
        : remaining == 0
            ? 'Tout est fait'
            : '$remaining à faire sur $total';

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Wf.paper,
        border: Border.all(color: Wf.line),
        borderRadius: BorderRadius.circular(Wf.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Cette semaine', style: theme.textTheme.titleSmall),
              ),
              Text(
                weekRangeLabel(controller.weekStart),
                style: theme.textTheme.bodySmall?.copyWith(color: Wf.muted),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            headline,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          LinearProgressIndicator(
            value: total == 0 ? 0 : done / total,
            minHeight: 8,
            semanticsLabel: 'Progression de la semaine',
            semanticsValue: '$done faites sur $total',
          ),
        ],
      ),
    );
  }
}
