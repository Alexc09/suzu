import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import '../../../core/theme/map_colors.dart';
import '../layout/town_layout.dart';
import 'house_shape.dart';
import 'town_scene.dart';
import 'town_walk.dart';

const _roadWidth = 11.0;
const _roadLineWidth = 1.5;
const _roadLineDash = 5.0;
const _roadLineGap = 7.0;
const _groundEdgeWidth = 1.5;
const _squareEdgeWidth = 1.0;
const _fountainShare = 0.16;

/// A tree's shadow lies a little to the right and is this much flatter than the tree.
const _treeShadowRight = 2.0;
const _treeShadowDown = 0.7;
const _treeShadowHeight = 0.45;

/// The grass under the whole page, lighter where the light falls.
class GrassPainter extends CustomPainter {
  const GrassPainter(this.colors);

  final MapColors colors;

  // The glow is an oval around a point on the top edge, in shares of the page.
  static const _glowWidth = 1.2;
  static const _glowHeight = 0.8;
  static const _glowEnd = 0.7;
  static const _dayGlowX = 0.3;
  static const _eveningGlowX = 0.7;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final radius = size.width * _glowWidth;
    final flatten = size.height * _glowHeight / radius;
    final x = size.width * (colors.isDark ? _eveningGlowX : _dayGlowX);
    canvas
      ..save()
      ..scale(1, flatten)
      ..drawRect(
        Rect.fromLTWH(0, 0, size.width, size.height / flatten),
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(x, 0),
            radius,
            [colors.grassGlow, colors.grass],
            [0, _glowEnd],
          ),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(GrassPainter oldDelegate) => oldDelegate.colors != colors;
}

/// Everything in the town that stands still but the signs: roads, trees, patches and houses. Put it
/// in a `RepaintBoundary`: then it is painted again only for another scene (size, data), walk or
/// theme.
class TownPainter extends CustomPainter {
  const TownPainter({required this.scene, required this.colors, this.walk});

  final TownScene scene;
  final MapColors colors;

  /// The neighbourhoods off this walk are left to an [OffWalkPainter].
  final TownWalk? walk;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    // A faded patch would let the road under it show through.
    if (walk case final walk?) canvas.clipPath(_outside(walk.offWalk, size));
    _paintRoads(canvas);
    canvas.restore();
    for (final tree in scene.layout.trees) {
      paintTree(canvas, tree, color: colors.tree, shade: colors.shade);
    }
    _paintNeighbourhoods(canvas, walk?.onWalk ?? scene.neighbourhoods, colors);
  }

  void _paintRoads(Canvas canvas) {
    final roads = Path();
    for (final road in scene.layout.roads) {
      roads
        ..moveTo(road.from.dx, road.from.dy)
        ..quadraticBezierTo(road.bend.dx, road.bend.dy, road.to.dx, road.to.dy);
    }
    final line = Path();
    for (final road in roads.computeMetrics()) {
      for (var at = 0.0; at < road.length; at += _roadLineDash + _roadLineGap) {
        line.addPath(road.extractPath(at, at + _roadLineDash), Offset.zero);
      }
    }
    void stroke(Path path, Color color, double width) => canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = width,
    );
    stroke(roads, colors.road, _roadWidth);
    stroke(line, colors.roadLine, _roadLineWidth);
  }

  @override
  bool shouldRepaint(TownPainter oldDelegate) =>
      !identical(oldDelegate.scene, scene) ||
      !identical(oldDelegate.walk, walk) ||
      oldDelegate.colors != colors;
}

/// The neighbourhoods that [walk] does not go to, apart from the town so that they can fade.
class OffWalkPainter extends CustomPainter {
  const OffWalkPainter({required this.walk, required this.colors});

  final TownWalk walk;
  final MapColors colors;

  @override
  void paint(Canvas canvas, Size size) => _paintNeighbourhoods(canvas, walk.offWalk, colors);

  @override
  bool shouldRepaint(OffWalkPainter oldDelegate) =>
      !identical(oldDelegate.walk, walk) || oldDelegate.colors != colors;
}

void _paintNeighbourhoods(Canvas canvas, List<Neighbourhood> neighbourhoods, MapColors colors) {
  for (final neighbourhood in neighbourhoods) {
    final own = colors.ofGenre(neighbourhood.kind.genre, shade: neighbourhood.shade);
    _paintGround(canvas, neighbourhood.place, own, colors);
    for (final house in neighbourhood.houses) {
      _paintHouse(canvas, house, own, colors);
    }
  }
}

/// All of a town of [size] but the patches of [neighbourhoods], which never overlap.
Path _outside(List<Neighbourhood> neighbourhoods, Size size) {
  final outside = Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(Offset.zero & size);
  for (final neighbourhood in neighbourhoods) {
    outside.addPath(_groundOf(neighbourhood.place), Offset.zero);
  }
  return outside;
}

Path _groundOf(TownPlace place) {
  Offset at(Offset p) => place.centre + p.scale(place.radius, place.radiusY);
  final start = at(place.shape.start);
  final ground = Path()..moveTo(start.dx, start.dy);
  for (final curve in place.shape.curves) {
    final (c1, c2, end) = (at(curve.control1), at(curve.control2), at(curve.end));
    ground.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, end.dx, end.dy);
  }
  return ground..close();
}

void _paintGround(Canvas canvas, TownPlace place, NeighbourhoodColors own, MapColors colors) {
  _fillAndEdge(canvas, _groundOf(place), own.ground, own.groundEdge, _groundEdgeWidth);
  final square = place.square;
  _fillAndEdge(canvas, Path()..addOval(square), own.square, own.squareEdge, _squareEdgeWidth);
  canvas.drawCircle(
    square.center,
    math.min(square.width, square.height) * _fountainShare,
    Paint()..color = colors.fountain,
  );
}

void _fillAndEdge(Canvas canvas, Path path, Color fill, Color edge, double edgeWidth) => canvas
  ..drawPath(path, Paint()..color = fill)
  ..drawPath(
    path,
    Paint()
      ..color = edge
      ..style = PaintingStyle.stroke
      ..strokeWidth = edgeWidth,
  );

void _paintHouse(Canvas canvas, TownHouse house, NeighbourhoodColors own, MapColors colors) {
  canvas.save();
  moveToHouse(canvas, house);
  void fill(Path path, Color color) => canvas.drawPath(path, Paint()..color = color);
  fill(HouseShape.sideWall, own.sideWall);
  fill(HouseShape.front, own.wall);
  fill(HouseShape.gable, own.wall);
  fill(HouseShape.roof, own.roof);
  fill(HouseShape.eave, own.eave);
  fill(HouseShape.chimney, own.chimney);
  for (final (i, window) in house.windows.indexed) {
    fill(HouseShape.windows[i], switch (window) {
      HouseWindow.lit => colors.litWindow,
      HouseWindow.evening => colors.eveningWindow,
      HouseWindow.dark => colors.darkWindow,
    });
  }
  fill(HouseShape.door, own.door);
  canvas.restore();
}

/// One tree seen from above, with its shadow.
void paintTree(
  Canvas canvas,
  TownTree tree, {
  required Color color,
  required Color shade,
  double shadowRight = _treeShadowRight,
}) {
  final (:centre, :radius) = tree;
  canvas
    ..drawOval(
      Rect.fromCenter(
        center: centre + Offset(shadowRight, radius * _treeShadowDown),
        width: radius * 2,
        height: radius * 2 * _treeShadowHeight,
      ),
      Paint()..color = shade,
    )
    ..drawCircle(centre, radius, Paint()..color = color);
}

/// Lets [HouseShape]'s box of 100 × 100 fall on [house].
void moveToHouse(Canvas canvas, TownHouse house) => canvas.transform(houseTransform(house).storage);

/// From [HouseShape]'s box to the place of [house] in the town.
Matrix4 houseTransform(TownHouse house) {
  final scale = house.box.width / HouseShape.boxSize;
  return Matrix4.translationValues(house.box.left, house.box.top, 0)
    ..scaleByDouble(scale, scale, 1, 1);
}
