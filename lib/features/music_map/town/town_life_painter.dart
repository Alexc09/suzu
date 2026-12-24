import 'dart:math' as math;

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import '../../../core/theme/map_colors.dart';
import 'house_shape.dart';
import 'town_painter.dart';
import 'town_scene.dart';
import 'town_walk.dart';

/// Where a loop of [period] that started [ahead] of time 0 stands at [time], 0 to 1.
double _part(Duration time, Duration period, [Duration ahead = Duration.zero]) =>
    (time + ahead).inMicroseconds % period.inMicroseconds / period.inMicroseconds;

/// The small movements on the ground, over the still town and under its signs: smoke from a few
/// chimneys and windows whose light goes out for a moment. Leave it out with "Remove animations".
class TownLifePainter extends CustomPainter {
  TownLifePainter({required this.scene, required this.colors, required this.time, this.walk})
    : super(repaint: time);

  final TownScene scene;
  final MapColors colors;
  final ValueListenable<Duration> time;

  /// Off this walk nothing moves.
  final TownWalk? walk;

  static const _flicker = Duration(seconds: 7);
  static const _smoke = Duration(milliseconds: 4800);
  static const _puffDelay = Duration(milliseconds: 1600);
  static const _puffFull = 0.3;
  static const _puffStart = Offset(0, 10);
  static const _puffEnd = Offset(3, -12);
  static const _puffStartSize = 0.6;
  static const _puffEndSize = 1.3;

  @override
  void paint(Canvas canvas, Size size) {
    final light = _lightAt(_part(time.value, _flicker));
    final window = Paint()..color = Color.lerp(colors.darkWindow, colors.litWindow, light)!;
    for (final neighbourhood in walk?.onWalk ?? scene.neighbourhoods) {
      for (final house in neighbourhood.houses) {
        if (!house.flickers && !house.smokes) continue;
        canvas.save();
        moveToHouse(canvas, house);
        if (house.flickers) canvas.drawPath(HouseShape.windows.first, window);
        if (house.smokes) _paintSmoke(canvas);
        canvas.restore();
      }
    }
  }

  /// 1 = lit, 0 = out: out from 70% to 90% of the loop.
  static double _lightAt(double part) {
    if (part < 0.6) return 1;
    if (part < 0.7) return 1 - Curves.easeInOut.transform((part - 0.6) / 0.1);
    if (part < 0.9) return 0;
    return Curves.easeInOut.transform(math.min(1, (part - 0.9) / 0.1));
  }

  void _paintSmoke(Canvas canvas) {
    for (final (i, puff) in HouseShape.smoke.indexed) {
      final part = _part(time.value, _smoke, _puffDelay * i);
      final opacity = part < _puffFull
          ? Curves.easeOut.transform(part / _puffFull)
          : 1 - Curves.easeOut.transform((part - _puffFull) / (1 - _puffFull));
      final way = Curves.easeOut.transform(part);
      canvas.drawCircle(
        puff.centre + Offset.lerp(_puffStart, _puffEnd, way)!,
        puff.radius * (_puffStartSize + (_puffEndSize - _puffStartSize) * way),
        Paint()..color = colors.smoke.withValues(alpha: colors.smoke.a * opacity),
      );
    }
  }

  @override
  bool shouldRepaint(TownLifePainter oldDelegate) =>
      !identical(oldDelegate.scene, scene) ||
      !identical(oldDelegate.walk, walk) ||
      oldDelegate.colors != colors;
}

/// Two birds that fly over the town by day. Not in a dark theme, and not with "Remove animations".
class BirdsPainter extends CustomPainter {
  BirdsPainter({required this.colors, required this.time}) : super(repaint: time);

  final MapColors colors;
  final ValueListenable<Duration> time;

  static const _birds = [
    (flight: Duration(seconds: 26), ahead: Duration(seconds: 4), height: 0.14, size: 1.0),
    (flight: Duration(seconds: 34), ahead: Duration(seconds: 19), height: 0.09, size: 0.8),
  ];
  static const _flap = Duration(milliseconds: 600);

  /// A flight starts this far left of the page and goes this much further than its width.
  static const _start = -24.0;
  static const _extraWay = 60.0;
  static const _drop = 30.0;

  static const _wing = Size(8, 6);
  static const _wingsDownTurn = 14 * math.pi / 180;
  static const _wingsDownHeight = 0.7;
  static const _lineWidth = 1.6;

  /// The right wing, from the body up and out.
  static final Path _wingLine = Path()
    ..moveTo(0, 0)
    ..quadraticBezierTo(_wing.width * 0.25, -_wing.height, _wing.width, -_wing.height * 0.7);

  @override
  void paint(Canvas canvas, Size size) {
    if (colors.isDark) return;
    canvas.clipRect(Offset.zero & size);
    final bothWays = _part(time.value, _flap * 2) * 2;
    final flap = Curves.easeInOut.transform(bothWays <= 1 ? bothWays : 2 - bothWays);
    final line = Paint()
      ..color = colors.bird
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = _lineWidth;
    for (final bird in _birds) {
      final part = _part(time.value, bird.flight, bird.ahead);
      canvas
        ..save()
        ..translate(
          _start + part * (size.width + _extraWay) + _wing.width,
          size.height * bird.height + part * _drop + _wing.height,
        )
        ..scale(bird.size);
      for (final side in const [-1.0, 1.0]) {
        canvas
          ..save()
          ..scale(side, 1)
          ..rotate(_wingsDownTurn * flap)
          ..scale(1, 1 - (1 - _wingsDownHeight) * flap)
          ..drawPath(_wingLine, line)
          ..restore();
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(BirdsPainter oldDelegate) => oldDelegate.colors != colors;
}
