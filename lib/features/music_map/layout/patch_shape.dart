import 'dart:math' as math;
import 'dart:ui' show Offset;

import 'stable_random.dart';

const _corners = 9;

/// One curved piece of a patch's edge: from the end of the piece before it to [end].
typedef PatchCurve = ({Offset control1, Offset control2, Offset end});

/// The uneven round edge of a patch of ground, around (0, 0) with a radius of about 1.
class PatchShape {
  const PatchShape._(this.start, this.curves);

  /// [wobble] is how far the edge goes in and out, as a share of the radius.
  factory PatchShape.seeded(int seed, {required double wobble}) {
    final random = SeededRandom(seed);
    final turn = random.next() * 2 * math.pi;
    final points = [
      for (var i = 0; i < _corners; i++)
        Offset.fromDirection(
          turn + i / _corners * 2 * math.pi,
          1 + random.nextCentred() * 2 * wobble,
        ),
    ];
    Offset at(int i) => points[i % _corners];
    // A smooth line through all points (Catmull-Rom, written as cubic curves).
    return PatchShape._(points.first, [
      for (var i = 0; i < _corners; i++)
        (
          control1: at(i) + (at(i + 1) - at(i + _corners - 1)) / 6,
          control2: at(i + 1) - (at(i + 2) - at(i)) / 6,
          end: at(i + 1),
        ),
    ]);
  }

  final Offset start;
  final List<PatchCurve> curves;

  /// [perCurve] points on every curve, for measuring.
  List<Offset> outline({int perCurve = 8}) {
    final points = <Offset>[];
    var from = start;
    for (final curve in curves) {
      for (var i = 0; i < perCurve; i++) {
        final t = i / perCurve;
        final u = 1 - t;
        points.add(
          from * (u * u * u) +
              curve.control1 * (3 * u * u * t) +
              curve.control2 * (3 * u * t * t) +
              curve.end * (t * t * t),
        );
      }
      from = curve.end;
    }
    return points;
  }
}
