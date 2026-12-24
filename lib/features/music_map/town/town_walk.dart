import 'dart:math' as math;
import 'dart:ui' show PointMode;

import 'package:flutter/rendering.dart';

import '../../../core/theme/map_colors.dart';
import '../../../data/music_map/map_kind.dart';
import 'town_scene.dart';
import 'town_signs.dart';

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

/// A bent leg is looked at as this many straight pieces.
const _legPieces = 64;

/// The line is looked at every so many pixels for the place of an arrow.
const _arrowStep = 3.0;

/// A stretch between two signs with fewer steps than this has no room for an arrow.
const _fewestArrowSteps = 3;

/// An arrow points to where the line is this many steps further on: not back over a turn.
const _arrowReach = 2;

/// Half an arrow: this far around a sign none has its middle.
const _arrowRoom = 8.0;

/// A sign shows this many stop numbers at most.
const mostNumbersOnSign = 3;
const _numberGap = ' · ';
const _moreNumbers = '…';

/// The line from one square to the next.
typedef WalkLeg = ({Offset from, Offset bend, Offset to});

/// A walk over a [TownScene], measured once for as long as the scene, the stops and the signs stay.
class TownWalk {
  TownWalk._(this.stops, this.onWalk, this.offWalk, this.legs, this._line);

  /// The walk over [stops], which may go to a neighbourhood more than once, in a town of [box].
  /// [signs] are all that hang in it: the arrows stay clear of them.
  factory TownWalk.over(TownScene scene, List<MapKind> stops, Size box, List<TownSign> signs) {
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
      _WalkLinePaths(legs, coveredBySigns(signs)),
    );
  }

  final List<MapKind> stops;

  /// The neighbourhoods it goes to, and the others, in the order of the scene.
  final List<Neighbourhood> onWalk;
  final List<Neighbourhood> offWalk;
  final List<WalkLeg> legs;
  final _WalkLinePaths _line;

  /// One for each leg that has room for it, in the order of [legs].
  List<WalkArrow> get arrows => _line.arrows;
}

/// The numbers of the stops in each neighbourhood that a walk over [stops] goes to; the first is 1.
Map<MapKind, List<int>> walkNumbers(List<MapKind> stops) {
  final numbers = <MapKind, List<int>>{};
  for (final (i, kind) in stops.indexed) {
    (numbers[kind] ??= []).add(i + 1);
  }
  return numbers;
}

/// [numbers] as they stand on a sign: "2 · 4", or "1 · 3 · 5 · …" when there are more than [most].
String walkNumbersOnSign(List<int> numbers, {int most = mostNumbersOnSign}) =>
    [...numbers.take(most), if (numbers.length > most) _moreNumbers].join(_numberGap);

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
  _WalkLinePaths(List<WalkLeg> legs, List<Rect> covered) {
    for (final leg in legs) {
      final points = _pointsOf(leg);
      under.addPolygon(points, false);
      dots.addAll(pointsAlong(points, walkDotStep));
      if (arrowOn(points, covered) case final arrow?) {
        arrows.add(arrow);
        addWalkArrow(arrowsPath, arrow);
      }
    }
  }

  final Path under = Path();
  final List<Offset> dots = [];
  final List<WalkArrow> arrows = [];
  final Path arrowsPath = Path();
}

List<Offset> _pointsOf(WalkLeg leg) => [
  for (var i = 0; i <= _legPieces; i++)
    if (i / _legPieces case final t)
      leg.from * ((1 - t) * (1 - t)) + leg.bend * (2 * t * (1 - t)) + leg.to * (t * t),
];

/// Where an arrow has its middle and where it points to (radians).
typedef WalkArrow = ({Offset middle, double direction});

/// Where no arrow of a line under [signs] may have its middle.
List<Rect> coveredBySigns(List<TownSign> signs) => [
  for (final sign in signs) ...[
    sign.board.inflate(_arrowRoom),
    ?sign.numbersBoard?.inflate(_arrowRoom),
  ],
];

/// The arrow of the line through [points]: in the middle of its longest stretch outside [covered],
/// pointing the way the line goes. Null when there is no room for one.
WalkArrow? arrowOn(List<Offset> points, List<Rect> covered) {
  final way = pointsAlong(points, _arrowStep);
  var (longestFrom, longest, from) = (0, 0, 0);
  for (final (i, point) in way.indexed) {
    if (covered.any((board) => board.contains(point))) {
      from = i + 1;
    } else if (i + 1 - from > longest) {
      (longestFrom, longest) = (from, i + 1 - from);
    }
  }
  if (longest < _fewestArrowSteps) return null;
  final middle = longestFrom + longest ~/ 2;
  final on = way[math.min(middle + _arrowReach, way.length - 1)] - way[middle];
  if (on == Offset.zero) return null;
  return (middle: way[middle], direction: on.direction);
}

/// Points every [step] along the line through [points], from its first point on.
List<Offset> pointsAlong(List<Offset> points, double step) {
  final along = <Offset>[if (points.isNotEmpty) points.first];
  // How far the next one is from the start of the piece.
  var next = step;
  for (var i = 1; i < points.length; i++) {
    final from = points[i - 1];
    final way = points[i] - from;
    final length = way.distance;
    for (; next <= length; next += step) {
      along.add(from + way * (next / length));
    }
    next -= length;
  }
  return along;
}

final Path _arrow = Path()
  ..moveTo(-5.5, -6)
  ..lineTo(6, 0)
  ..lineTo(-5.5, 6)
  ..close();

/// Adds [arrow] to [arrows].
void addWalkArrow(Path arrows, WalkArrow arrow) {
  final (:middle, :direction) = arrow;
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

/// The dotted footpath of a walk with its arrows: over the town, under its signs.
class TownWalkPainter extends CustomPainter {
  const TownWalkPainter({required this.walk, required this.colors});

  final TownWalk walk;
  final MapColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final line = walk._line;
    paintWalkLine(canvas, colors, under: line.under, dots: line.dots, arrows: line.arrowsPath);
  }

  @override
  bool shouldRepaint(TownWalkPainter oldDelegate) =>
      !identical(oldDelegate.walk, walk) || oldDelegate.colors != colors;
}
