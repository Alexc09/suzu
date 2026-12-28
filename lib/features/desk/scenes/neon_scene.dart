import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/oklch.dart';
import '../desk_parts.dart';
import '../desk_progress_bar.dart';
import '../desk_scene.dart';
import '../desk_touch.dart';

/// A night in neon light: a low striped sun, and a grid on the ground that comes slowly towards you.
/// Measures: tonal-desk.css.
const neonScene = DeskScene(id: 'neon', name: _name, backdrop: _backdrop, build: _build);

String _name(AppLocalizations l10n) => l10n.deskSceneNeon;

/// Never seen: the scene paints sky and ground beyond the canvas itself, so that the horizon stays
/// under the sun in a window of any shape and while the scene drifts.
Decoration _backdrop(DeskSceneData data) => BoxDecoration(color: _ground);

final Color _ground = oklch(0.1, 0.04, 290);

Widget _build(BuildContext context, DeskSceneData data) {
  final isUpright = data.isUpright;
  final words = _Words(data: data);
  return Stack(
    clipBehavior: Clip.none,
    children: [
      Positioned.fill(
        child: RepaintBoundary(
          child: CustomPaint(painter: _NightPainter(sunWidth: isUpright ? 240 : 220)),
        ),
      ),
      Positioned.fill(child: _MovingLines(isMoving: data.isMoving)),
      Positioned(
        left: isUpright ? 90 : 70,
        top: isUpright ? 104 : 90,
        child: DeskKey(
          label: null,
          onPressed: data.actions.playPause,
          builder: (context, isPressed) => _Cover(data: data, size: isUpright ? 232 : 200),
        ),
      ),
      if (isUpright)
        Positioned(
          left: 32,
          right: 32,
          top: 372,
          bottom: 282,
          child: DeskShrinkToFit(width: 348, alignment: Alignment.topCenter, child: words),
        )
      else
        Positioned(
          left: 604,
          right: 44,
          top: 26,
          bottom: 96,
          // 62% of the words' height lies above the middle of the canvas.
          child: DeskShrinkToFit(width: 267, alignment: const Alignment(-1, 0.24), child: words),
        ),
    ],
  );
}

class _Cover extends StatelessWidget {
  const _Cover({required this.data, required this.size});

  static const double _radius = 8;
  static const double _tube = 2;

  final DeskSceneData data;
  final double size;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(_radius),
      boxShadow: [
        deskGlow(blur: 46, color: oklch(0.6, 0.2, 340, 0.45)),
        deskGlow(blur: 18, color: oklch(0.7, 0.14, 200, 0.65)),
        BoxShadow(color: oklch(0.85, 0.11, 200), spreadRadius: _tube),
      ],
    ),
    child: DeskCover(data: data, size: size, radius: _radius),
  );
}

class _Words extends StatelessWidget {
  const _Words({required this.data});

  final DeskSceneData data;

  @override
  Widget build(BuildContext context) => DeskWords(
    data: data,
    isCentered: data.isUpright,
    titleColor: oklch(0.9, 0.09, 200),
    titleStyle: TextStyle(
      fontStyle: FontStyle.italic,
      fontWeight: FontWeight.w800,
      fontSize: data.isUpright ? 29 : 25,
      height: 1.2,
      shadows: [deskGlow(blur: 12, color: oklch(0.7, 0.14, 200, 0.75))],
    ),
    artistStyle: TextStyle(
      color: oklch(0.8, 0.13, 340),
      shadows: [deskGlow(blur: 10, color: oklch(0.62, 0.2, 340, 0.7))],
    ),
    below: [
      const SizedBox(height: 22),
      DeskDragArea(
        data: data,
        isSpoken: true,
        child: DeskProgressBar(
          progress: data.progress,
          height: 3,
          color: oklch(0.86, 0.11, 200),
          trackColor: oklch(0.42, 0.08, 300, 0.55),
          glow: deskGlow(blur: 8, color: oklch(0.75, 0.14, 200)),
        ),
      ),
    ],
  );
}

/// The lines across the ground, the only ones that move.
class _MovingLines extends StatelessWidget {
  const _MovingLines({required this.isMoving});

  /// In this time every line comes to the place of the next one.
  static const _oneLine = Duration(milliseconds: 2400);

  /// A step moves the nearest line by 1.3 dp.
  static const _stepsPerSecond = 20;

  final bool isMoving;

  @override
  Widget build(BuildContext context) => DeskSteps(
    isMoving: isMoving,
    period: _oneLine,
    stepsPerSecond: _stepsPerSecond,
    builder: (context, share) => RepaintBoundary(
      child: CustomPaint(painter: NeonLinesPainter(share: share)),
    ),
  );
}

/// The grid on the ground as the design's CSS sees it: a plane that ends at the lower edge of the
/// canvas, leans back by 70 degrees and is looked at from 240 dp away, level with the horizon.
@immutable
class _Ground {
  _Ground(this.canvas) : horizon = canvas.height * _horizonShare;

  static const double _horizonShare = 0.7;
  static const double _eyeDistance = 240;
  static const double _lean = 70 * math.pi / 180;

  static const double cell = 44;
  static const double line = 2;

  /// The plane as shares of the canvas's width and of the ground's height.
  static const double _widthShare = 2.2;
  static const double _lengthShare = 4;

  /// The lines fade in from the horizon to here.
  static const double _fadeShare = 0.3;

  /// It goes on this far below the canvas, for a window that is higher than the canvas.
  static const double nearest = -2 * cell;

  final Size canvas;
  final double horizon;

  double get height => canvas.height - horizon;
  double get halfWidth => canvas.width * _widthShare / 2;

  /// The plane's whole length; lines are counted from its far end.
  double get length => height * _lengthShare;

  /// Where the plane goes behind the horizon.
  double get farthest => height / math.cos(_lean);

  double _shrinkAt(double distance) => _eyeDistance / (_eyeDistance + distance * math.sin(_lean));

  /// The place on the canvas of what lies [side] from the middle and [distance] along the plane.
  Offset project(double side, double distance) {
    final shrink = _shrinkAt(distance);
    return Offset(
      canvas.width / 2 + side * shrink,
      horizon + (height - distance * math.cos(_lean)) * shrink,
    );
  }

  Paint paintOf(double opacity) => Paint()
    ..shader = ui.Gradient.linear(Offset(0, horizon), Offset(0, horizon + height * _fadeShare), [
      oklch(0.64, 0.21, 340, 0),
      oklch(0.64, 0.21, 340, opacity),
    ]);
}

/// All that stands still: the sky, the sun, the ground and the lines that lead to the horizon.
class _NightPainter extends CustomPainter {
  const _NightPainter({required this.sunWidth});

  static const double _beyond = 1000;
  static const double _sunOpacity = 0.5;
  static const double _sunStripe = 10;
  static const double _sunGap = 5;
  static const double _lineOpacity = 0.45;

  final double sunWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final ground = _Ground(size);
    _paintSkyAndGround(canvas, size, ground.horizon);
    _paintSun(canvas, Offset(size.width / 2, ground.horizon));
    _paintLines(canvas, ground);
  }

  void _paintSkyAndGround(Canvas canvas, Size size, double horizon) {
    final all = (Offset.zero & size).inflate(_beyond);
    canvas
      ..drawRect(
        Rect.fromLTRB(all.left, all.top, all.right, horizon),
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, Offset(0, horizon), [
            oklch(0.13, 0.05, 295),
            oklch(0.21, 0.09, 330),
          ]),
      )
      ..drawRect(Rect.fromLTRB(all.left, horizon, all.right, all.bottom), Paint()..color = _ground);
  }

  /// Half a sun on the horizon, cut into stripes.
  void _paintSun(Canvas canvas, Offset middle) {
    final radius = sunWidth / 2;
    final paint = Paint()
      ..shader = ui.Gradient.linear(middle.translate(0, -radius), middle, [
        oklch(0.7, 0.13, 62, _sunOpacity),
        oklch(0.56, 0.19, 350, _sunOpacity),
      ]);
    canvas
      ..save()
      ..clipPath(Path()..addOval(Rect.fromCircle(center: middle, radius: radius)));
    for (var above = _sunGap; above < radius; above += _sunGap + _sunStripe) {
      canvas.drawRect(
        Rect.fromLTWH(middle.dx - radius, middle.dy - above - _sunStripe, sunWidth, _sunStripe),
        paint,
      );
    }
    canvas.restore();
  }

  void _paintLines(Canvas canvas, _Ground ground) {
    // The middle of the canvas is the middle of a cell.
    const first = _Ground.cell / 2;
    final perSide = ((ground.halfWidth - first) / _Ground.cell).floor();
    final lines = Path();
    for (var number = -perSide - 1; number <= perSide; number++) {
      final left = first + number * _Ground.cell;
      lines.addPolygon([
        ground.project(left, ground.farthest),
        ground.project(left + _Ground.line, ground.farthest),
        ground.project(left + _Ground.line, _Ground.nearest),
        ground.project(left, _Ground.nearest),
      ], true);
    }
    canvas.drawPath(lines, ground.paintOf(_lineOpacity));
  }

  @override
  bool shouldRepaint(_NightPainter oldDelegate) => oldDelegate.sunWidth != sunWidth;
}

/// The lines across, on their way from the horizon to the viewer.
class NeonLinesPainter extends CustomPainter {
  NeonLinesPainter({required this.share}) : super(repaint: share);

  static const double _opacity = 0.5;

  /// How far the lines are on the way to the next one's place.
  final ValueListenable<double> share;

  @override
  void paint(Canvas canvas, Size size) {
    final ground = _Ground(size);
    final lines = Path();
    final first = (ground.length - share.value * _Ground.cell) % _Ground.cell + _Ground.nearest;
    for (var far = first; far < ground.farthest; far += _Ground.cell) {
      final near = far - _Ground.line;
      lines.addPolygon([
        ground.project(-ground.halfWidth, far),
        ground.project(ground.halfWidth, far),
        ground.project(ground.halfWidth, near),
        ground.project(-ground.halfWidth, near),
      ], true);
    }
    canvas.drawPath(lines, ground.paintOf(_opacity));
  }

  @override
  bool shouldRepaint(NeonLinesPainter oldDelegate) => oldDelegate.share != share;
}
