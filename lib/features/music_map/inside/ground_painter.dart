import 'package:flutter/widgets.dart';

import '../layout/patch_shape.dart';

const _wobble = 0.06;

/// The oval patch of ground under the covers, with an uneven edge.
class GroundPainter extends CustomPainter {
  GroundPainter({required this.patch, required this.seed, required this.color});

  final Rect patch;
  final int seed;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final shape = PatchShape.seeded(seed, wobble: _wobble);
    Offset place(Offset p) =>
        patch.center + Offset(p.dx * patch.width / 2, p.dy * patch.height / 2);
    final start = place(shape.start);
    final path = Path()..moveTo(start.dx, start.dy);
    for (final curve in shape.curves) {
      final a = place(curve.control1);
      final b = place(curve.control2);
      final end = place(curve.end);
      path.cubicTo(a.dx, a.dy, b.dx, b.dy, end.dx, end.dy);
    }
    canvas.drawPath(path..close(), Paint()..color = color);
  }

  @override
  bool shouldRepaint(GroundPainter old) =>
      old.patch != patch || old.seed != seed || old.color != color;
}
