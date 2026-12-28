import 'package:flutter/material.dart';

import '../../core/theme/app_icons.dart';
import '../../core/theme/app_motion.dart';
import 'desk_parts.dart';

/// The round play sign in the middle of a cover that plays and pauses. It fades in while the song
/// is paused; [face] is the picture behind the icon.
class DeskPlaySign extends StatelessWidget {
  const DeskPlaySign({
    super.key,
    required this.isShown,
    required this.isPressed,
    required this.iconColor,
    required this.face,
  });

  static const double _size = 76;
  static const double _iconSize = 44;
  static const double _hiddenScale = 0.85;
  static const double _pressedScale = 0.92;
  static const Duration _fade = Duration(milliseconds: 250);

  final bool isShown;
  final bool isPressed;
  final Color iconColor;
  final Widget face;

  @override
  Widget build(BuildContext context) {
    final fade = AppMotion.isReduced(context) ? Duration.zero : _fade;
    return AnimatedOpacity(
      opacity: isShown ? 1 : 0,
      duration: fade,
      curve: Curves.ease,
      child: AnimatedScale(
        scale: isShown ? 1 : _hiddenScale,
        duration: fade,
        curve: Curves.ease,
        child: DeskPressScale(
          isPressed: isPressed,
          pressedScale: _pressedScale,
          child: SizedBox.square(
            dimension: _size,
            child: Stack(
              fit: StackFit.expand,
              children: [
                face,
                Icon(AppIcons.playArrow, size: _iconSize, fill: 1, color: iconColor),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Smaller at once while pressed, and back in 80 ms.
class DeskPressScale extends StatelessWidget {
  const DeskPressScale({
    super.key,
    required this.isPressed,
    required this.pressedScale,
    required this.child,
  });

  static const Duration _release = Duration(milliseconds: 80);

  final bool isPressed;
  final double pressedScale;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedScale(
    scale: isPressed ? pressedScale : 1,
    duration: isPressed || AppMotion.isReduced(context) ? Duration.zero : _release,
    child: child,
  );
}

/// A see-through disc with a [ring] along its edge. Its [shadow] lies only around it, as in CSS:
/// a BoxShadow would show through the disc.
class DeskDiscPainter extends CustomPainter {
  const DeskDiscPainter({
    required this.fill,
    required this.ring,
    required this.ringWidth,
    this.shadow,
    this.innerGlow,
  });

  final Color fill;
  final Color ring;
  final double ringWidth;
  final BoxShadow? shadow;

  /// Light from the ring inwards; its place and spread are not used.
  final BoxShadow? innerGlow;

  @override
  void paint(Canvas canvas, Size size) {
    final disc = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(size.height / 2));
    if (shadow case final shadow?) {
      final beyond = shadow.blurRadius * 2 + shadow.offset.distance;
      final around = Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(disc.outerRect.inflate(beyond))
        ..addRRect(disc);
      canvas
        ..save()
        ..clipPath(around)
        ..drawRRect(disc.shift(shadow.offset), shadow.toPaint())
        ..restore();
    }
    canvas.drawRRect(disc, Paint()..color = fill);
    if (innerGlow case final glow?) {
      paintDeskInnerShadow(
        canvas,
        disc.deflate(ringWidth),
        blur: glow.blurSigma * 2,
        color: glow.color,
      );
    }
    canvas.drawRRect(
      disc.deflate(ringWidth / 2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = ringWidth
        ..color = ring,
    );
  }

  @override
  bool shouldRepaint(DeskDiscPainter oldDelegate) =>
      oldDelegate.fill != fill ||
      oldDelegate.ring != ring ||
      oldDelegate.ringWidth != ringWidth ||
      oldDelegate.shadow != shadow ||
      oldDelegate.innerGlow != innerGlow;
}
