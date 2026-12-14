import 'package:flutter/material.dart';

import '../../state/deadlines_controller.dart';

/// Affiche un indicateur pendant le chargement, un message + « Réessayer »
/// en cas d'erreur de lecture de la base, sinon le contenu de [builder].
class LoadGate extends StatelessWidget {
  const LoadGate({super.key, required this.controller, required this.builder});

  final DeadlinesController controller;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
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
    return builder(context);
  }
}
