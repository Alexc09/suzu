import 'package:flutter/widgets.dart';

import '../layout/patch_shape.dart';
import '../layout/town_layout.dart' show TownTree;
import '../town/town_painter.dart' show paintTree;
import 'inside_song.dart';

const _wobble = 0.06;
const _edgeWidth = 1.5;
const _treeShadowRight = 3.0;

/// The oval patch of ground under the covers, with an uneven edge and a few trees.
class GroundPainter extends CustomPainter {
  GroundPainter({
    required this.patch,
    required this.trees,
    required this.seed,
    required this.colors,
  });

  final Rect patch;
  final List<TownTree> trees;
  final int seed;
  final InsideColors colors;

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
    path.close();
    canvas
      ..drawPath(path, Paint()..color = colors.ground)
      ..drawPath(
        path,
        Paint()
          ..color = colors.groundEdge
          ..style = PaintingStyle.stroke
          ..strokeWidth = _edgeWidth,
      );
    for (final tree in trees) {
      paintTree(
        canvas,
        tree,
        color: colors.tree,
        shade: colors.shade,
        shadowRight: _treeShadowRight,
      );
    }
  }

  @override
  bool shouldRepaint(GroundPainter old) =>
      old.patch != patch || old.trees != trees || old.seed != seed || old.colors != colors;
}
