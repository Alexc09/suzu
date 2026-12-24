import 'dart:math' as math;

import '../../../data/music_map/map_kind.dart';

/// The town of the music map: a home for every [MapKind], in the enum's order. A part lives beside
/// its kind, on a small circle around the kind's home: two homes at the same point would never be
/// pushed apart.
final mapTownTuning = TownTuning(
  homes: [
    ..._homesOfTheNine,
    for (final kind in MapKind.values)
      if (kind.isPart) _homeOfPart(kind),
  ],
);

const _homesOfTheNine = [
  (x: 0.20, y: 0.66),
  (x: 0.30, y: 0.88),
  (x: 0.50, y: 0.70),
  (x: 0.22, y: 0.40),
  (x: 0.42, y: 0.18),
  (x: 0.52, y: 0.44),
  (x: 0.76, y: 0.22),
  (x: 0.80, y: 0.52),
  (x: 0.76, y: 0.84),
];

/// How far a part's home is from its kind's, as a share of the width and height.
const _partDistance = 0.05;

/// The golden angle: any number of parts spreads evenly, and a new last one moves no other.
final _partAngle = math.pi * (3 - math.sqrt(5));

({double x, double y}) _homeOfPart(MapKind part) {
  final home = _homesOfTheNine[part.base.index];
  final number = part.index - MapKind.values.indexWhere((k) => k.isPart && k.base == part.base);
  final angle = number * _partAngle;
  return (x: home.x + _partDistance * math.cos(angle), y: home.y + _partDistance * math.sin(angle));
}

/// The numbers of the town's layout. Lengths are in dp; a "share" is a part of the length named.
class TownTuning {
  const TownTuning({
    this.homes = _homesOfTheNine,
    this.padding = 14,
    this.fill = 0.44,
    this.sizeStep = 0.1,
    this.smallestShare = 0.34,
    this.gap = 6,
    this.gapShare = 0.18,
    this.largestGrowth = 1.6,
    this.patchHeight = 0.84,
    this.patchWobble = 0.08,
    this.fewestHouses = 3,
    this.mostHouses = 12,
    this.areaPerHouse = 280,
    this.houseGap = 0.12,
    this.largestHouseShare = 0.62,
    this.blockWidthShare = 1.5,
    this.blockHeightShare = 1.0,
    this.blockLiftShare = 0.14,
    this.roadBend = 0.12,
    this.mostTrees = 16,
    this.treeTries = 70,
    this.smallestTree = 5,
    this.largestTree = 9,
    this.treeGap = 6,
    this.roadHalfWidth = 5.5,
  });

  /// Where each neighbourhood would like to be, as shares of the width and height, in the order of
  /// the song counts. The default has the nine kinds of music only, [mapTownTuning] every one.
  final List<({double x, double y})> homes;

  /// Free edge around all patches.
  final double padding;

  /// Share of the box the patches cover before they are pushed apart.
  final double fill;

  /// Patch sizes go up in these steps, so a few new songs change no size and so no place.
  final double sizeStep;

  /// The smallest patch, as a share of the biggest.
  final double smallestShare;

  /// The gap between two patches: at least [gap], or [gapShare] of the biggest radius.
  final double gap;
  final double gapShare;

  /// How much the whole group may grow to fill the box.
  final double largestGrowth;

  /// A patch is this much flatter than it is wide, as seen from slightly above.
  final double patchHeight;

  /// How far a patch's edge goes in and out, as a share of its radius.
  final double patchWobble;

  /// Houses of a neighbourhood: one per [areaPerHouse] of radius × radius, within these limits and
  /// never more than it has songs.
  final int fewestHouses;
  final int mostHouses;
  final double areaPerHouse;

  /// The street between two houses, as a share of the biggest house.
  final double houseGap;

  /// Shares of the patch's radius: the biggest house, the block of houses, and how far the block
  /// sits above the middle (the sign goes under it).
  final double largestHouseShare;
  final double blockWidthShare;
  final double blockHeightShare;
  final double blockLiftShare;

  /// How far a road's bend point lies beside the straight line, as a share of its length.
  final double roadBend;

  final int mostTrees;
  final int treeTries;

  /// Radius of a tree.
  final double smallestTree;
  final double largestTree;

  /// Free ground around a tree.
  final double treeGap;

  /// Half the width a road is drawn with: trees keep off it.
  final double roadHalfWidth;
}

/// The numbers of the round song buttons inside a neighbourhood, in dp unless named otherwise.
class SpotTuning {
  const SpotTuning({
    this.fill = 0.36,
    this.smallestBase = 54,
    this.largestBase = 104,
    this.lastSizeShare = 0.7,
    this.sizeCurve = 0.7,
    this.moreSizeShare = 0.74,
    this.leastDiameter = 48,
    this.wantedGap = 14,
    this.leastGap = 8,
    this.labelEdge = 12,
    this.leastOvalShare = 0.5,
    this.mostSongs = 24,
    this.sizeGroup = 8,
  });

  /// Share of the box the buttons cover before the size limits.
  final double fill;

  /// Limits of the biggest button's diameter. In a small box it may still get smaller.
  final double smallestBase;
  final double largestBase;

  /// The last song's button as a share of the first one's, and how fast the size drops to it.
  final double lastSizeShare;
  final double sizeCurve;

  /// "And N more" as a share of the first button.
  final double moreSizeShare;

  /// The smallest button a finger can hit well (Android's minimum). Where the songs do not fit
  /// at this size, fewer of them show.
  final double leastDiameter;

  /// The gap the buttons are pushed to, and the smallest that is accepted. The least gap is also
  /// what two floating covers may move towards each other.
  final double wantedGap;
  final double leastGap;

  /// How far the words under "and N more" may go past the oval.
  final double labelEdge;

  /// A few songs get a smaller patch, but never smaller than this share of the box.
  final double leastOvalShare;

  final int mostSongs;

  /// Songs are put into groups of this many by plays; a song keeps its spot inside its group.
  final int sizeGroup;
}
