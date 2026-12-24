import 'dart:ui';

import '../layout/song_spots.dart';
import '../layout/stable_random.dart';
import '../layout/town_layout.dart' show TownTree;

const _most = 7;
const _tries = 120;
const _seedStep = 3;
const _smallest = 6.0;
const _bigger = 5.0;

/// How far from the middle a tree may stand, as a share of the ground, squared.
const _reach = 0.8;
const _spread = 0.9;
const _clearOfCover = 18.0;
const _clearOfTree = 4.0;
const _clearOfSign = Offset(90, 22);

/// A few trees on the open neighbourhood's [ground], where neither a cover nor the [sign] is.
List<TownTree> groundTrees({
  required Rect ground,
  required List<SongSpot> spots,
  required Offset sign,
  required int seed,
}) {
  final random = SeededRandom(seed + _seedStep);
  final trees = <TownTree>[];
  for (var i = 0; i < _tries && trees.length < _most; i++) {
    final way = Offset(random.next() * 2 - 1, random.next() * 2 - 1) * _spread;
    final radius = _smallest + random.next() * _bigger;
    if (way.distanceSquared > _reach) continue;
    final centre = ground.center + way.scale(ground.width / 2, ground.height / 2);
    final toSign = centre - sign;
    if (toSign.dx.abs() < _clearOfSign.dx && toSign.dy.abs() < _clearOfSign.dy) continue;
    bool isNear(Offset other, double room) => (other - centre).distance < room + radius;
    if (spots.any((s) => isNear(s.centre, s.diameter / 2 + _clearOfCover))) continue;
    if (trees.any((t) => isNear(t.centre, t.radius + _clearOfTree))) continue;
    trees.add((centre: centre, radius: radius));
  }
  return trees;
}
