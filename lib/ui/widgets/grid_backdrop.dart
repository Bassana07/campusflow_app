import 'package:flutter/material.dart';

import '../theme.dart';

/// Fond quadrillé du wireframe : lignes tous les 8 dp, renforcées tous les
/// 48 dp (taille des cibles tactiles).
///
/// Le `CustomPaint` reste toujours dans l'arbre (même grille masquée) pour
/// que l'état de l'écran ne soit pas réinitialisé quand on l'active.
class GridBackdrop extends StatelessWidget {
  const GridBackdrop({super.key, required this.visible, required this.child});

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Wf.paper,
      child: CustomPaint(
        painter: _GridPainter(visible: visible),
        child: child,
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  const _GridPainter({required this.visible});

  final bool visible;

  @override
  void paint(Canvas canvas, Size size) {
    if (!visible) return;
    final minor = Paint()
      ..color = Wf.gridMinor
      ..strokeWidth = 1;
    final major = Paint()
      ..color = Wf.gridMajor
      ..strokeWidth = 1;
    const step = Wf.unit;
    const majorEvery = 6; // 6 × 8 dp = 48 dp

    for (var i = 0; i * step <= size.width; i++) {
      final x = i * step;
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        i % majorEvery == 0 ? major : minor,
      );
    }
    for (var i = 0; i * step <= size.height; i++) {
      final y = i * step;
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        i % majorEvery == 0 ? major : minor,
      );
    }
  }

  @override
  bool shouldRepaint(_GridPainter oldDelegate) =>
      oldDelegate.visible != visible;
}
