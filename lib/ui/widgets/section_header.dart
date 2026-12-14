import 'package:flutter/material.dart';

import '../theme.dart';

/// En-tête de section (jour, « En retard »…).
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.label,
    this.caption,
    this.trailing,
    this.emphasized = false,
  });

  final String label;

  /// Précision après le titre (ex. la date complète pour « Aujourd'hui »).
  final String? caption;

  /// Texte aligné à droite (ex. « 2 à faire »).
  final String? trailing;

  /// Ajoute une icône d'horloge (utilisé pour « En retard »).
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final titleStyle = theme.textTheme.titleSmall?.copyWith(
      fontWeight: FontWeight.w700,
      color: Wf.ink,
    );
    final captionStyle = theme.textTheme.bodySmall?.copyWith(color: Wf.muted);

    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Row(
          children: [
            if (emphasized) ...[
              const Icon(Icons.schedule, size: 20, color: Wf.ink),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: label, style: titleStyle),
                    if (caption != null)
                      TextSpan(text: '  ${caption!}', style: captionStyle),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 8),
              Text(trailing!, style: captionStyle),
            ],
          ],
        ),
      ),
    );
  }
}

/// Message affiché quand une liste est vide.
class EmptyNote extends StatelessWidget {
  const EmptyNote({super.key, required this.title, required this.hint});

  final String title;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          const Icon(Icons.event_available, size: 32, color: Wf.muted),
          const SizedBox(height: 8),
          Text(
            title,
            style: theme.textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            hint,
            style: theme.textTheme.bodyMedium?.copyWith(color: Wf.muted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
