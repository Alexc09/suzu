import 'package:flutter/material.dart';

import '../../core/theme/app_motion.dart';
import 'desk_parts.dart';

/// How a kind of metal key looks, up and down.
@immutable
class DeskMetalLook {
  const DeskMetalLook({
    required this.up,
    required this.down,
    required this.topRadius,
    required this.bottomRadius,
    required this.lightLine,
    required this.edge,
    required this.edgeHeight,
    required this.shadow,
    required this.innerShadow,
    required this.travel,
  });

  /// Upper and lower colour.
  final (Color, Color) up;
  final (Color, Color) down;

  final double topRadius;
  final double bottomRadius;

  /// Opacity of the light on the upper edge.
  final double lightLine;

  /// The side of the key that shows below it while it is up.
  final Color edge;
  final double edgeHeight;

  final ({double y, double blur, double opacity}) shadow;

  /// Falls into the key while it is down.
  final ({double y, double blur, double opacity}) innerShadow;

  /// So far the key goes down.
  final double travel;
}

/// The picture of a metal key with [child] on it. It is down at once and comes up in 80 ms.
class DeskMetalKey extends StatelessWidget {
  const DeskMetalKey({super.key, required this.look, required this.isDown, required this.child});

  static const _comingUp = Duration(milliseconds: 80);

  final DeskMetalLook look;
  final bool isDown;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: isDown ? 1 : 0),
    duration: isDown || AppMotion.isReduced(context) ? Duration.zero : _comingUp,
    builder: (context, down, child) => Transform.translate(
      offset: Offset(0, look.travel * down),
      child: CustomPaint(painter: _MetalPainter(look, down), child: child),
    ),
    child: Center(child: child),
  );
}

class _MetalPainter extends CustomPainter {
  const _MetalPainter(this.look, this.down);

  /// What still shows of the edge while the key is down.
  static const double _edgeWhenDown = 1;

  final DeskMetalLook look;

  /// From 0, up, to 1.
  final double down;

  @override
  void paint(Canvas canvas, Size size) {
    final key = RRect.fromRectAndCorners(
      Offset.zero & size,
      topLeft: Radius.circular(look.topRadius),
      topRight: Radius.circular(look.topRadius),
      bottomLeft: Radius.circular(look.bottomRadius),
      bottomRight: Radius.circular(look.bottomRadius),
    );
    final up = 1 - down;
    final (:y, :blur, :opacity) = look.shadow;
    if (up > 0) paintDeskShadow(canvas, key, y: y, blur: blur, opacity: opacity * up);
    final edge = _edgeWhenDown + (look.edgeHeight - _edgeWhenDown) * up;
    canvas.drawRRect(key.shift(Offset(0, edge)), Paint()..color = look.edge);
    final colors = [
      Color.lerp(look.up.$1, look.down.$1, down)!,
      Color.lerp(look.up.$2, look.down.$2, down)!,
    ];
    canvas.drawRRect(key, Paint()..shader = deskGradient(key.outerRect, 180, colors));
    if (up > 0) paintDeskLightLine(canvas, key, opacity: look.lightLine * up);
    if (down > 0) {
      paintDeskInnerShadow(
        canvas,
        key,
        y: look.innerShadow.y,
        blur: look.innerShadow.blur,
        color: Colors.black.withValues(alpha: look.innerShadow.opacity * down),
      );
    }
  }

  @override
  bool shouldRepaint(_MetalPainter oldDelegate) =>
      oldDelegate.down != down || oldDelegate.look != look;
}
