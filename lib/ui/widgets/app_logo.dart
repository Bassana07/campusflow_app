import 'package:flutter/material.dart';

import '../theme.dart';

/// Logo CampusFlow (calendrier + coche), affiché depuis `assets/icon/`.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/icon/campusflow_icon.png',
      width: size,
      height: size,
      // Décodé à ~3× la taille d'affichage : inutile de charger 1024 px.
      cacheWidth: (size * 3).round(),
      semanticLabel: 'Logo CampusFlow',
      errorBuilder: (context, error, stackTrace) =>
          Icon(Icons.event_available, size: size, color: Wf.accent),
    );
  }
}
