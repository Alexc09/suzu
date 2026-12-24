import 'dart:math' as math;
import 'dart:ui' show PointMode;

import 'package:flutter/rendering.dart';

import '../../../core/theme/map_colors.dart';
import '../../../data/music_map/map_kind.dart';
import 'town_scene.dart';

/// How far a leg's bend lies beside its middle, as a share of the leg. Always to the same hand, so
/// that going there and back again draws two paths side by side.
const _bend = 0.18;

/// The line keeps this far from the edges of the town: half an arrow with its edge.
const _edge = 8.0;
const _underWidth = 9.0;
const _underOpacity = 0.7;
const _dotSize = 4.5;
const walkDotStep = 9.0;
const _arrowEdgeWidth = 2.5;
const _arrowEdgeOpacity = 0.8;

/// A sign has room for this many stop numbers.
const _mostNumbers = 3;
const _numberGap = ' · ';
const _moreNumbers = '…';

/// The line from one square to the next, with an arrow in its middle.
typedef WalkLeg = ({Offset from, Offset bend, Offset to});

/// A walk over a [TownScene], measured once for as long as the scene and the stops stay.
class TownWalk {
  TownWalk._(this.stops, this.onWalk, this.offWalk, this.legs, this._line);

  /// The walk over [stops], which may go to a neighbourhood more than once, in a town of [box].
  factory TownWalk.over(TownScene scene, List<MapKind> stops, Size box) {
    final squares = {for (final n in scene.neighbourhoods) n.kind: n.place.square.center};
    final way = [for (final kind in stops) ?squares[kind]];
    // Twice the same way is one line.
    final legs = <WalkLeg>{
      for (var i = 1; i < way.length; i++)
        if (way[i] != way[i - 1]) _legOf(way[i - 1], way[i], box),
    }.toList();
    return TownWalk._(
      stops,
      [...scene.neighbourhoods.where((n) => stops.contains(n.kind))],
      [...scene.neighbourhoods.where((n) => !stops.contains(n.kind))],
      legs,
      _WalkLinePaths(legs),
    );
  }

  final List<MapKind> stops;

  /// The neighbourhoods it goes to, and the others, in the order of the scene.
  final List<Neighbourhood> onWalk;
  final List<Neighbourhood> offWalk;
  final List<WalkLeg> legs;
  final _WalkLinePaths _line;
}

/// The numbers of the stops in each neighbourhood that a walk over [stops] goes to; the first is 1.
Map<MapKind, List<int>> walkNumbers(List<MapKind> stops) {
  final numbers = <MapKind, List<int>>{};
  for (final (i, kind) in stops.indexed) {
    (numbers[kind] ??= []).add(i + 1);
  }
  return numbers;
}

/// [numbers] as they stand on a sign: "2 · 4", or "1 · 3 · 5 · …" when there are more.
String walkNumbersOnSign(List<int> numbers) => [
  ...numbers.take(_mostNumbers),
  if (numbers.length > _mostNumbers) _moreNumbers,
].join(_numberGap);

WalkLeg _legOf(Offset from, Offset to, Size box) {
  final way = to - from;
  final bend = (from + to) / 2 + Offset(-way.dy, way.dx) * _bend;
  // A curve never leaves the triangle of its ends and its bend.
  double inside(double at, double length) =>
      at.clamp(math.min(_edge, length / 2), math.max(length - _edge, length / 2));
  return (
    from: from,
    bend: Offset(inside(bend.dx, box.width), inside(bend.dy, box.height)),
    to: to,
  );
}

class _WalkLinePaths {
  _WalkLinePaths(List<WalkLeg> legs) {
    for (final leg in legs) {
      final (:from, :bend, :to) = leg;
      final line = Path()
        ..moveTo(from.dx, from.dy)
        ..quadraticBezierTo(bend.dx, bend.dy, to.dx, to.dy);
      under.addPath(line, Offset.zero);
      for (final metric in line.computeMetrics()) {
        for (var at = 0.0; at < metric.length; at += walkDotStep) {
          dots.add(metric.getTangentForOffset(at)!.position);
        }
      }
      addWalkArrow(arrows, leg.middle, (to - from).direction);
    }
  }

  final Path under = Path();
  final List<Offset> dots = [];
  final Path arrows = Path();
}

final Path _arrow = Path()
  ..moveTo(-5.5, -6)
  ..lineTo(6, 0)
  ..lineTo(-5.5, 6)
  ..close();

/// Adds an arrow at [middle] to [arrows], pointing to [direction] (radians).
void addWalkArrow(Path arrows, Offset middle, double direction) {
  final place = Matrix4.identity()
    ..translateByDouble(middle.dx, middle.dy, 0, 1)
    ..rotateZ(direction);
  arrows.addPath(_arrow, Offset.zero, matrix4: place.storage);
}

/// A walk's line in its colours: [under] is the way, [dots] and [arrows] lie on it.
void paintWalkLine(
  Canvas canvas,
  MapColors colors, {
  required Path under,
  required List<Offset> dots,
  required Path arrows,
}) {
  Paint stroke(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = width;
  canvas
    ..drawPath(under, stroke(colors.surface.withValues(alpha: _underOpacity), _underWidth))
    ..drawPoints(PointMode.points, dots, stroke(colors.walk, _dotSize))
    ..drawPath(arrows, stroke(colors.surface.withValues(alpha: _arrowEdgeOpacity), _arrowEdgeWidth))
    ..drawPath(arrows, Paint()..color = colors.walk);
}

extension WalkLegMiddle on WalkLeg {
  /// Where its arrow is. The line runs parallel to its two ends there.
  Offset get middle => from * 0.25 + bend * 0.5 + to * 0.25;
}

/// The dotted footpath of a walk with an arrow on each leg: over the town, under its signs.
class TownWalkPainter extends CustomPainter {
  const TownWalkPainter({required this.walk, required this.colors});

  final TownWalk walk;
  final MapColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final line = walk._line;
    paintWalkLine(canvas, colors, under: line.under, dots: line.dots, arrows: line.arrows);
  }

  @override
  bool shouldRepaint(TownWalkPainter oldDelegate) =>
      !identical(oldDelegate.walk, walk) || oldDelegate.colors != colors;
}
