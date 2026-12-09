import 'package:flutter/material.dart';

/// The sign of Chords (a piece of a guitar's neck with two fingers), drawn because the icon font has
/// none. Takes its size and colour from the [IconTheme], as an [Icon] does.
class ChordsIcon extends StatelessWidget {
  const ChordsIcon({super.key, this.size, this.color});

  final double? size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    return CustomPaint(
      size: Size.square(size ?? theme.size ?? _ChordsIconPainter.gridSize),
      painter: _ChordsIconPainter(color ?? theme.color ?? Theme.of(context).colorScheme.onSurface),
    );
  }
}

class _ChordsIconPainter extends CustomPainter {
  const _ChordsIconPainter(this.color);

  final Color color;

  /// The drawing is 24 × 24, in the line weight of the other icons.
  static const double gridSize = 24;
  static const double _lineWidth = 1.8;
  static const double _nutWidth = 3;
  static const double _fingerRadius = 2.5;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / gridSize, size.height / gridSize);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = _nutWidth;
    canvas.drawLine(const Offset(5, 4.5), const Offset(19, 4.5), line);
    line.strokeWidth = _lineWidth;
    for (final x in const [5.0, 12.0, 19.0]) {
      canvas.drawLine(Offset(x, 4), Offset(x, 21), line);
    }
    for (final y in const [12.5, 20.5]) {
      canvas.drawLine(Offset(5, y), Offset(19, y), line);
    }
    final finger = Paint()..color = color;
    canvas.drawCircle(const Offset(12, 8.6), _fingerRadius, finger);
    canvas.drawCircle(const Offset(19, 16.5), _fingerRadius, finger);
  }

  @override
  bool shouldRepaint(_ChordsIconPainter oldDelegate) => oldDelegate.color != color;
}
