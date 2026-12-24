import 'dart:math' as math;
import 'dart:ui' show Offset, Rect, Size;

import '../../../data/music_map/map_kind.dart';
import 'patch_shape.dart';
import 'stable_random.dart';
import 'town_block.dart';
import 'town_plots.dart';
import 'town_tuning.dart';

const _treeSeed = 11;
const _roadSamples = 24;

/// One neighbourhood: its patch of ground, its square, its houses and the room for its sign.
class TownPlace {
  const TownPlace({
    required this.kind,
    required this.centre,
    required this.radius,
    required this.radiusY,
    required this.shape,
    required this.square,
    required this.houses,
    required this.sign,
    required this.numbers,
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

  /// Where its sign hangs, and the room for the numbers of a walk straight above it. Both lie on no
  /// other patch.
  final Rect sign;
  final Rect numbers;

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
  const TownLayout({
    required this.places,
    required this.roads,
    required this.trees,
    required this.width,
    required this.height,
  });

  final List<TownPlace> places;
  final List<TownRoad> roads;
  final List<TownTree> trees;
  final double width;
  final double height;
}

/// The whole town on a page of [width], from what it must know of each neighbourhood, in any order:
/// as high as [room], or higher when the neighbourhoods need it. One without songs is left out. The
/// same input always gives the same town.
TownLayout layoutTown({
  required List<PlotOrder> orders,
  required double width,
  required double room,
  TownTuning tuning = const TownTuning(),
}) {
  final TownPlots(:plots, :height) = layoutPlots(orders: orders, width: width, room: room);
  final songs = {for (final order in orders) order.kind: order.songs};
  final places = [for (final plot in plots) _place(plot, songs[plot.kind]!, tuning)];
  final roads = _roads(places, tuning);
  return TownLayout(
    places: places,
    roads: roads,
    trees: _trees(places, roads, Size(width, height), tuning),
    width: width,
    height: height,
  );
}

TownPlace _place(TownPlot plot, int songs, TownTuning tuning) {
  final seed = stableHash(plot.kind.tag);
  // The edge goes out by the wobble: it must stay in the plot.
  final r = plot.reach / (1 + tuning.patchWobble);
  // The houses stand between the top of the patch and the sign, which must not cover them.
  final top = plot.centre.dy - r * tuning.blockTopShare;
  final height = math.min(r * tuning.blockHeightShare, plot.sign.top - tuning.signGap - top);
  final wanted = (r * height / tuning.areaPerHouse).round().clamp(
    tuning.fewestHouses,
    tuning.mostHouses,
  );
  final block = layoutBlock(
    houseCount: math.min(songs, wanted),
    seed: seed,
    width: r * tuning.blockWidthShare,
    height: height,
    largestHouse: r * tuning.largestHouseShare,
    gap: tuning.houseGap,
  );
  final middle = Offset(plot.centre.dx, top + height / 2);
  return TownPlace(
    kind: plot.kind,
    centre: plot.centre,
    radius: r,
    radiusY: r * tuning.patchHeight,
    shape: PatchShape.seeded(seed, wobble: tuning.patchWobble),
    square: block.square.shift(middle),
    houses: [for (final house in block.houses) house.shift(middle)],
    sign: plot.sign,
    numbers: plot.numbers,
  );
}

/// The shortest set of roads that joins every neighbourhood, square to square.
List<TownRoad> _roads(List<TownPlace> places, TownTuning tuning) {
  if (places.isEmpty) return const [];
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

/// A few trees on the grass, clear of the patches, the signs with the numbers over them, the roads,
/// the edge and each other.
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
    final crown = Rect.fromCircle(center: centre, radius: room);
    if (places.any((p) => p.sign.overlaps(crown) || p.numbers.overlaps(crown))) continue;
    if (onRoads.any((p) => (p - centre).distance < room + tuning.roadHalfWidth)) continue;
    if (trees.any((t) => (t.centre - centre).distance < t.radius + room)) continue;
    trees.add((centre: centre, radius: radius));
  }
  return trees;
}
