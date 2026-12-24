import 'dart:collection';
import 'dart:math' as math;
import 'dart:ui' show Offset;

import '../../../data/config/tuning.dart';
import '../../../data/music_map/map_kind.dart';
import 'town_layout.dart';

/// The neighbourhoods that the line through [points] visits, in order. A stop is added where the
/// line enters a neighbourhood's oval or starts inside one, unless it is the last stop already.
/// Whole pieces of line are tested, not only their ends: a fast finger jumps over a small oval.
///
/// [before] are the stops of the line so far, when [points] go on from its last point. Stops after
/// the first [mostStops] are ignored.
List<MapKind> stopsAlongLine(
  List<Offset> points,
  TownLayout town, {
  required int mostStops,
  List<MapKind> before = const [],
}) {
  final stops = [...before];
  for (var i = 0; i < points.length; i++) {
    // The first point alone is a piece without length: the line may start inside an oval.
    final from = points[math.max(0, i - 1)];
    final entered = [
      for (final place in town.places)
        if (_entry(from, points[i], place) case final at?) (at: at, place: place),
    ]..sort((a, b) => a.at.compareTo(b.at));
    for (final (at: _, :place) in entered) {
      if (stops.lastOrNull != place.kind && stops.length < mostStops) stops.add(place.kind);
    }
  }
  return stops;
}

/// Where the piece of line [from]–[to] enters the oval of [place], as a share of its length: 0 when
/// it starts inside. Null when it stays outside or only touches the edge.
double? _entry(Offset from, Offset to, TownPlace place) {
  // Stretched so that the oval is a circle of radius 1 around (0, 0).
  Offset inCircle(Offset p) => (p - place.centre).scale(1 / place.radius, 1 / place.radiusY);
  final start = inCircle(from);
  final way = inCircle(to) - start;
  final outside = start.distanceSquared - 1;
  if (outside < 0) return 0;
  // |start + t × way| = 1, solved for the smaller t.
  final towards = -(start.dx * way.dx + start.dy * way.dy);
  final root = towards * towards - way.distanceSquared * outside;
  if (towards <= 0 || root <= 0) return null;
  final at = (towards - math.sqrt(root)) / way.distanceSquared;
  return at < 1 ? at : null;
}

/// The line while the finger draws it: its points and the stops so far. A stop never goes away
/// again, also not when old points are dropped.
class WalkLine {
  WalkLine(this._town, this._tuning);

  final TownLayout _town;
  final MusicMapTuning _tuning;
  List<Offset> _points = [];
  List<MapKind> _stops = [];
  List<int> _stopStarts = [];

  // Views, not copies: the points are read on every frame while the finger moves.
  List<Offset> get points => UnmodifiableListView(_points);
  List<MapKind> get stops => List.unmodifiable(_stops);

  /// For each stop the place in [points] of the point that reached it.
  List<int> get stopStarts => UnmodifiableListView(_stopStarts);

  /// The finger is at [point], in the town's coordinates. False when that is too near the last point
  /// to count.
  bool add(Offset point) {
    final last = _points.lastOrNull;
    if (last != null && (point - last).distance < _tuning.walkLineGap) return false;
    _stops = stopsAlongLine(
      [?last, point],
      _town,
      mostStops: _tuning.mostWalkStops,
      before: _stops,
    );
    while (_stopStarts.length < _stops.length) {
      _stopStarts.add(_points.length);
    }
    _points.add(point);
    if (_points.length >= _tuning.walkLinePoints) _dropEverySecond();
    return true;
  }

  /// A long scribble can't grow without limit. The newest point stays: the next piece starts there.
  void _dropEverySecond() {
    final newest = _points.length - 1;
    _points = [
      for (final (i, point) in _points.indexed)
        if ((newest - i).isEven) point,
    ];
    // A stop at a dropped point starts at the next one that is left.
    _stopStarts = [for (final start in _stopStarts) _points.length - 1 - (newest - start) ~/ 2];
  }
}
