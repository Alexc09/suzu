import 'dart:math' as math;
import 'dart:ui' show Offset, Rect, Size;

import '../../../data/music_map/map_kind.dart';
import 'patch_shape.dart';
import 'stable_random.dart';
import 'town_block.dart';
import 'town_tuning.dart';

const _roundingError = 1e-9;
const _shrink = 0.92;
const _mostShrinks = 40;
const _mostPushes = 240;

/// Part of the gap that may be missing after the pushing.
const _gapSlack = 0.5;

/// Patches count at least this much when their total size is worked out.
const _leastAreaShare = 0.12;
const _treeSeed = 11;
const _roadSamples = 24;

/// One neighbourhood: its patch of ground, its square and its houses.
class TownPlace {
  const TownPlace({
    required this.kind,
    required this.centre,
    required this.radius,
    required this.radiusY,
    required this.shape,
    required this.square,
    required this.houses,
  });

  final MapKind kind;
  final Offset centre;

  /// Half the width and half the height of the patch; [shape] is stretched to them.
  final double radius;
  final double radiusY;
  final PatchShape shape;

  /// The square in the middle, where the roads end.
  final Rect square;

  /// The houses, for the most played song first.
  final List<Rect> houses;

  /// The edge of the patch on the map, for measuring.
  List<Offset> outline() => [for (final p in shape.outline()) centre + p.scale(radius, radiusY)];
}

/// A road between two squares: a curve with one bend point. It is drawn under the patches.
class TownRoad {
  const TownRoad(this.from, this.bend, this.to);

  final Offset from;
  final Offset bend;
  final Offset to;

  Offset at(double t) => from * ((1 - t) * (1 - t)) + bend * (2 * t * (1 - t)) + to * (t * t);
}

typedef TownTree = ({Offset centre, double radius});

class TownLayout {
  const TownLayout({required this.places, required this.roads, required this.trees});

  final List<TownPlace> places;
  final List<TownRoad> roads;
  final List<TownTree> trees;
}

/// The whole town for a box of [box], from the songs per neighbourhood in any order. A neighbourhood
/// without songs is left out. The same input always gives the same town.
TownLayout layoutTown({
  required Map<MapKind, int> songCounts,
  required Size box,
  TownTuning tuning = const TownTuning(),
}) {
  final inner = Rect.fromLTRB(
    tuning.padding,
    tuning.padding,
    box.width - tuning.padding,
    box.height - tuning.padding,
  );
  final most = songCounts.values.fold(0, math.max);
  if (most <= 0 || inner.width <= 0 || inner.height <= 0) {
    return const TownLayout(places: [], roads: [], trees: []);
  }
  final places = [
    for (final circle in _circles(songCounts, most, inner, tuning))
      _place(circle, songCounts[circle.kind]!, tuning),
  ];
  final roads = _roads(places, tuning);
  return TownLayout(places: places, roads: roads, trees: _trees(places, roads, box, tuning));
}

class _Circle {
  _Circle(this.kind, this.share, this.radius, this.centre);

  final MapKind kind;
  final double share;
  double radius;
  Offset centre;
}

/// The patches of the town. One or two are as big as they would be with more neighbourhoods, up to
/// [TownTuning.fewestPlaces], and stand in the middle with open land around them.
List<_Circle> _circles(Map<MapKind, int> counts, int most, Rect inner, TownTuning tuning) {
  final kinds = {
    for (final MapEntry(:key, :value) in counts.entries)
      if (value > 0) key,
  };
  final missing = tuning.fewestPlaces - kinds.length;
  if (missing <= 0) return _placeCircles(counts, most, inner, tuning);
  final absent = MapKind.genres.map(MapKind.new).where((kind) => !kinds.contains(kind));
  final filledUp = {...counts, for (final kind in absent.take(missing)) kind: most};
  final circles = [
    for (final circle in _placeCircles(filledUp, most, inner, tuning))
      if (kinds.contains(circle.kind)) circle,
  ];
  final toMiddle = inner.center - _around(circles).center;
  for (final circle in circles) {
    circle.centre += toMiddle;
  }
  return circles;
}

Rect _around(List<_Circle> circles) => circles
    .map((c) => Rect.fromCircle(center: c.centre, radius: c.radius))
    .reduce((a, b) => a.expandToInclude(b));

/// The patches as circles near their homes, pushed apart until none touch, then grown as one group
/// to fill [inner].
List<_Circle> _placeCircles(Map<MapKind, int> counts, int most, Rect inner, TownTuning tuning) {
  final shares = {
    // Never sorted by count: the order takes part in the pushing.
    for (final kind in counts.keys.toList()..sort())
      if (counts[kind]! > 0) kind: _sizeShare(counts[kind]! / most, tuning.sizeStep),
  };
  final area = shares.values.fold(0.0, (sum, s) => sum + math.pow(math.max(_leastAreaShare, s), 2));
  var scale = math.sqrt(tuning.fill * inner.width * inner.height / (math.pi * area));
  late List<_Circle> circles;
  for (var tries = 0; tries < _mostShrinks; tries++, scale *= _shrink) {
    circles = [
      for (final MapEntry(key: kind, value: share) in shares.entries)
        _Circle(
          kind,
          share,
          scale * math.max(tuning.smallestShare, share),
          inner.topLeft +
              Offset(
                (0.1 + homeOf(kind).x * 0.8) * inner.width,
                (0.08 + homeOf(kind).y * 0.84) * inner.height,
              ),
        ),
    ];
    if (_pushApart(circles, inner, math.max(tuning.gap, scale * tuning.gapShare))) break;
  }
  final all = _around(circles);
  final growth = [
    inner.width / all.width,
    inner.height / all.height,
    tuning.largestGrowth,
  ].reduce(math.min);
  for (final c in circles) {
    c.centre = inner.center + (c.centre - all.center) * growth;
    c.radius *= growth;
  }
  return circles;
}

/// √(songs / most songs), rounded up to a step.
double _sizeShare(double songShare, double step) =>
    (math.sqrt(songShare) / step - _roundingError).ceil() * step;

/// True when all circles got (nearly) their gap.
bool _pushApart(List<_Circle> circles, Rect inner, double gap) {
  for (var round = 0; round < _mostPushes; round++) {
    var moved = false;
    for (final (i, p) in circles.indexed) {
      for (final q in circles.skip(i + 1)) {
        final way = q.centre - p.centre;
        final distance = math.max(way.distance, 0.01);
        final need = p.radius + q.radius + gap;
        if (distance >= need) continue;
        final push = way * ((need - distance) / distance / 2);
        p.centre -= push;
        q.centre += push;
        moved = true;
      }
    }
    for (final c in circles) {
      // Not clamp(): a patch bigger than the box would make its limits cross.
      double within(double v, double low, double high) => math.max(low, math.min(high, v));
      final inside = Offset(
        within(c.centre.dx, inner.left + c.radius, inner.right - c.radius),
        within(c.centre.dy, inner.top + c.radius, inner.bottom - c.radius),
      );
      // Homes near the edge may touch only once their patches are inside.
      if (inside != c.centre) moved = true;
      c.centre = inside;
    }
    if (!moved) return true;
  }
  return circles.indexed.every(
    (p) => circles
        .skip(p.$1 + 1)
        .every(
          (q) => (q.centre - p.$2.centre).distance >= p.$2.radius + q.radius + gap * _gapSlack,
        ),
  );
}

TownPlace _place(_Circle circle, int songs, TownTuning tuning) {
  final seed = stableHash(circle.kind.tag);
  // The edge goes out by the wobble: it must stay in the circle, or big patches could touch.
  final r = circle.radius / (1 + tuning.patchWobble);
  final wanted = (r * r / tuning.areaPerHouse).round().clamp(
    tuning.fewestHouses,
    tuning.mostHouses,
  );
  final block = layoutBlock(
    houseCount: math.min(songs, wanted),
    seed: seed,
    width: r * tuning.blockWidthShare,
    height: r * tuning.blockHeightShare,
    largestHouse: r * tuning.largestHouseShare,
    gap: tuning.houseGap,
  );
  final middle = circle.centre - Offset(0, r * tuning.blockLiftShare);
  return TownPlace(
    kind: circle.kind,
    centre: circle.centre,
    radius: r,
    radiusY: r * tuning.patchHeight,
    shape: PatchShape.seeded(seed, wobble: tuning.patchWobble),
    square: block.square.shift(middle),
    houses: [for (final house in block.houses) house.shift(middle)],
  );
}

/// The shortest set of roads that joins every neighbourhood, square to square.
List<TownRoad> _roads(List<TownPlace> places, TownTuning tuning) {
  final joined = [places.first];
  final waiting = places.skip(1).toList();
  final roads = <TownRoad>[];
  while (waiting.isNotEmpty) {
    var from = joined.first;
    var to = waiting.first;
    double length(TownPlace a, TownPlace b) => (a.square.center - b.square.center).distance;
    for (final a in joined) {
      for (final b in waiting) {
        if (length(a, b) < length(from, to)) (from, to) = (a, b);
      }
    }
    joined.add(to);
    waiting.remove(to);
    final a = from.square.center;
    final b = to.square.center;
    final aside = Offset(a.dy - b.dy, b.dx - a.dx) * tuning.roadBend;
    roads.add(TownRoad(a, (a + b) / 2 + aside, b));
  }
  return roads;
}

/// A few trees on the grass, clear of the patches, the roads, the edge and each other.
List<TownTree> _trees(List<TownPlace> places, List<TownRoad> roads, Size box, TownTuning tuning) {
  final random = SeededRandom(_treeSeed);
  final onRoads = [
    for (final road in roads)
      for (var i = 0; i <= _roadSamples; i++) road.at(i / _roadSamples),
  ];
  final edge = tuning.largestTree + 1;
  final trees = <TownTree>[];
  if (box.width <= edge * 2 || box.height <= edge * 2) return trees;
  for (var i = 0; i < tuning.treeTries && trees.length < tuning.mostTrees; i++) {
    final centre = Offset(
      edge + random.next() * (box.width - edge * 2),
      edge + random.next() * (box.height - edge * 2),
    );
    final radius = tuning.smallestTree + random.next() * (tuning.largestTree - tuning.smallestTree);
    final room = radius + tuning.treeGap;
    bool onPatch(TownPlace p) {
      final reach = 1 + tuning.patchWobble;
      final way = centre - p.centre;
      return Offset(
            way.dx / (p.radius * reach + room),
            way.dy / (p.radiusY * reach + room),
          ).distance <
          1;
    }

    if (places.any(onPatch)) continue;
    if (onRoads.any((p) => (p - centre).distance < room + tuning.roadHalfWidth)) continue;
    if (trees.any((t) => (t.centre - centre).distance < t.radius + room)) continue;
    trees.add((centre: centre, radius: radius));
  }
  return trees;
}
