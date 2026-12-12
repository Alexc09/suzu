import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/brand_colors.dart';

/// Suzu's app icon, "Bell on a cord", as the launcher shows it: a Bright orange bell on white in a
/// squircle, edged with the theme's outline colour so the white tile shows on a light page. Used beside the wordmark on Welcome and About. Drawn from the same numbers as the
/// Android icon (tool/brand/make_icon.py): the 108 grid of an adaptive icon, of which the middle 72
/// shows. It is a picture only; the wordmark next to it says "Suzu".
class SuzuIcon extends StatelessWidget {
  const SuzuIcon({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: _SuzuIconPainter(edge: context.colors.outlineVariant),
      ),
    );
  }
}

class _SuzuIconPainter extends CustomPainter {
  const _SuzuIconPainter({required this.edge});

  /// The hairline round the tile: the app's standard border colour.
  final Color edge;

  // The edge's width on screen, in logical pixels, like the app's other borders.
  static const double _edgeWidth = 1;

  // The adaptive icon's grid, and the part of it a launcher shows: 18 to 90.
  static const double _grid = 108;
  static const double _middle = _grid / 2;
  static const Rect _gridRect = Rect.fromLTWH(0, 0, _grid, _grid);
  static const double _seenStart = 18;
  static const double _seenSize = 72;

  // The bell: body radius 19 at (54, 64); loop, band and slit sized from the radius.
  static const double _cx = 54;
  static const double _cy = 64;
  static const double _r = 19;
  static const double _loopRadius = _r * 0.24;
  static const double _loopWidth = _r * 0.16;
  static const double _loopCy = _cy - _r - _loopRadius * 0.85;
  static const double _loopTop = _loopCy - _loopRadius - _loopWidth / 2;
  static const double _cordWidth = 3.2;
  static const double _cordStart = -4;
  static const double _cordOverlap = 0.6;
  static const double _bandWidth = _r * 0.12;
  static const double _slitY = _cy + _r * 0.56;
  static const double _slitHalf = _r * 0.42;
  static const double _slitWidth = _r * 0.13;
  static const double _slitHoleRadius = _r * 0.14;

  // The squircle mask: |x|^4 + |y|^4 = 36^4 round the middle.
  static const int _squirclePoints = 144;
  static const double _squircleRadius = 36;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / _seenSize, size.height / _seenSize);
    canvas.translate(-_seenStart, -_seenStart);
    final squircle = _squircle();
    canvas.clipPath(squircle);
    canvas.drawRect(_gridRect, Paint()..color = BrandColors.iconBackground);

    // The orange bell on its own layer, so the band and slit can be cut out of it.
    canvas.saveLayer(_gridRect, Paint());
    final bell = Paint()
      ..color = BrandColors.bell
      ..isAntiAlias = true;
    canvas.drawLine(
      const Offset(_cx, _cordStart),
      const Offset(_cx, _loopTop + _cordOverlap),
      Paint.from(bell)
        ..style = PaintingStyle.stroke
        ..strokeWidth = _cordWidth
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      const Offset(_cx, _loopCy),
      _loopRadius,
      Paint.from(bell)
        ..style = PaintingStyle.stroke
        ..strokeWidth = _loopWidth,
    );
    canvas.drawCircle(const Offset(_cx, _cy), _r, bell);

    final hole = Paint()
      ..blendMode = BlendMode.clear
      ..isAntiAlias = true;
    final band = Path()
      ..moveTo(_cx - _r * 0.97, _cy - _r * 0.12)
      ..quadraticBezierTo(_cx, _cy + _r * 0.12, _cx + _r * 0.97, _cy - _r * 0.12);
    canvas.drawPath(
      band,
      Paint.from(hole)
        ..style = PaintingStyle.stroke
        ..strokeWidth = _bandWidth,
    );
    canvas.drawLine(
      const Offset(_cx - _slitHalf, _slitY),
      const Offset(_cx + _slitHalf, _slitY),
      Paint.from(hole)
        ..style = PaintingStyle.stroke
        ..strokeWidth = _slitWidth,
    );
    canvas.drawCircle(const Offset(_cx - _slitHalf, _slitY), _slitHoleRadius, hole);
    canvas.drawCircle(const Offset(_cx + _slitHalf, _slitY), _slitHoleRadius, hole);
    canvas.restore();

    // The edge: a stroke twice as wide, centred on the mask, of which the inner half shows.
    canvas.drawPath(
      squircle,
      Paint()
        ..color = edge
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 * _edgeWidth * _seenSize / size.width
        ..isAntiAlias = true,
    );
    canvas.restore();
  }

  static Path _squircle() {
    final path = Path();
    for (var i = 0; i < _squirclePoints; i++) {
      final angle = i / _squirclePoints * 2 * math.pi;
      final c = math.cos(angle);
      final s = math.sin(angle);
      final x = _middle + _squircleRadius * c.sign * math.sqrt(c.abs());
      final y = _middle + _squircleRadius * s.sign * math.sqrt(s.abs());
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    return path..close();
  }

  @override
  bool shouldRepaint(_SuzuIconPainter oldDelegate) => oldDelegate.edge != edge;
}
