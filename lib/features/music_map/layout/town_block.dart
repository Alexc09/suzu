import 'dart:math' as math;
import 'dart:ui' show Offset, Rect;

import 'stable_random.dart';

const _squareWidth = 1.1;
const _squareHeight = 0.7;
const _aspect = 1.5;
const _smallestHouse = 0.58;
const _sizeCurve = 0.7;

/// Streets are not ruled: each house moves by up to this share of the street.
const _streetWobble = 0.8;
const _touching = 1e-6;

/// The square in the middle of a neighbourhood and the houses around it, biggest first, centred on
/// (0, 0) and no bigger than [width] × [height]. The biggest house is at most [largestHouse] wide.
({Rect square, List<Rect> houses}) layoutBlock({
  required int houseCount,
  required int seed,
  required double width,
  required double height,
  required double largestHouse,
  required double gap,
}) {
  final placed = [Rect.fromCenter(center: Offset.zero, width: _squareWidth, height: _squareHeight)];
  for (var i = 0; i < houseCount; i++) {
    final part = i / math.max(1, houseCount - 1);
    placed.add(_nearestFree(placed, 1 - (1 - _smallestHouse) * math.pow(part, _sizeCurve), gap));
  }
  final random = SeededRandom(seed);
  for (var i = 1; i < placed.length; i++) {
    final reach = gap * _streetWobble;
    placed[i] = placed[i].translate(random.nextCentred() * reach, random.nextCentred() * reach);
  }
  final all = placed.reduce((a, b) => a.expandToInclude(b));
  final scale = math.min(math.min(width / all.width, height / all.height), largestHouse);
  Rect fitted(Rect r) => Rect.fromCenter(
    center: (r.center - all.center) * scale,
    width: r.width * scale,
    height: r.height * scale,
  );
  return (square: fitted(placed.first), houses: [for (final r in placed.skip(1)) fitted(r)]);
}

/// The place for a house of [size] that touches something already [placed] (with a street of [gap]
/// between them) and lies nearest the middle.
Rect _nearestFree(List<Rect> placed, double size, double gap) {
  Rect? best;
  var bestDistance = double.infinity;
  for (final other in placed) {
    final dx = (other.width + size) / 2 + gap;
    final dy = (other.height + size) / 2 + gap;
    for (final step in [
      Offset(dx, 0),
      Offset(0, dy),
      Offset(dx, dy),
      Offset(dx, -dy),
      Offset(dx / 2, dy),
      Offset(dx / 2, -dy),
      Offset(dx, dy / 2),
      Offset(dx, -dy / 2),
    ]) {
      for (final way in [step, -step]) {
        final centre = other.center + way;
        final distance = centre.dx * centre.dx / _aspect + centre.dy * centre.dy * _aspect;
        if (distance >= bestDistance) continue;
        final house = Rect.fromCenter(center: centre, width: size, height: size);
        if (placed.any(house.inflate(gap - _touching).overlaps)) continue;
        bestDistance = distance;
        best = house;
      }
    }
  }
  // Beside the outermost block there is always a free place.
  return best!;
}
