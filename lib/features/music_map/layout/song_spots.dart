import 'dart:math' as math;
import 'dart:ui' show Offset, Size;

import 'disc.dart';
import 'stable_random.dart';
import 'town_tuning.dart';

const _goldenAngle = 2.39996;
const _startReach = 0.34;
const _startWobble = 0.7;
const _circleShare = math.pi / 4;
const _shrink = 0.93;
const _mostShrinks = 40;
const _pushRounds = 160;

/// For this many rounds the buttons are also pulled a little to the middle.
const _pullRounds = 120;
const _pull = 0.995;
const _overPush = 0.3;

typedef SongSpot = ({Offset centre, double diameter});

/// The round buttons of one neighbourhood, around (0, 0): the middle of the oval.
class HoodSpots {
  const HoodSpots({required this.songs, required this.more, required this.oval});

  /// The biggest first.
  final List<SongSpot> songs;

  /// "And N more", when there is one.
  final SongSpot? more;

  /// The ground the buttons stay on: smaller than the box when there are only a few.
  final PatchOval oval;
}

/// Loose spots for [songCount] round buttons in the oval that fits in [box], none touching
/// another. [moreLabel] is the size of the words under "and N more"; null when all songs show.
/// Buttons get smaller when they would not fit.
HoodSpots layoutSpots({
  required int songCount,
  required Size box,
  required int seed,
  Size? moreLabel,
  SpotTuning tuning = const SpotTuning(),
}) => _layout(songCount, box, seed, moreLabel, tuning, leastDiameter: 0)!;

/// The spots for a neighbourhood of [songCount] songs, with as many of them on show as fit while
/// every button is big enough for a finger ([SpotTuning.leastDiameter]). The [hidden] ones are
/// behind "and N more"; [moreLabel] gives the size of its words. In a box too small for even
/// that, one song shows, smaller.
({HoodSpots spots, int hidden}) fitSpots({
  required int songCount,
  required Size box,
  required int seed,
  required Size Function(int hidden) moreLabel,
  SpotTuning tuning = const SpotTuning(),
}) {
  for (var shown = math.min(songCount, tuning.mostSongs); shown > 1; shown--) {
    final hidden = songCount - shown;
    final label = hidden == 0 ? null : moreLabel(hidden);
    final least = tuning.leastDiameter;
    final spots = _layout(shown, box, seed, label, tuning, leastDiameter: least);
    if (spots != null) return (spots: spots, hidden: hidden);
  }
  final hidden = math.max(0, songCount - 1);
  final spots = layoutSpots(
    songCount: songCount - hidden,
    box: box,
    seed: seed,
    moreLabel: hidden == 0 ? null : moreLabel(hidden),
    tuning: tuning,
  );
  return (spots: spots, hidden: hidden);
}

/// Null when a button would be smaller than [leastDiameter].
HoodSpots? _layout(
  int songCount,
  Size box,
  int seed,
  Size? moreLabel,
  SpotTuning tuning, {
  required double leastDiameter,
}) {
  final count = songCount + (moreLabel == null ? 0 : 1);
  final shares = [
    for (var i = 0; i < songCount; i++)
      1 - (1 - tuning.lastSizeShare) * math.pow(i / math.max(1, count - 1), tuning.sizeCurve),
    if (moreLabel != null) tuning.moreSizeShare,
  ];
  final whole = PatchOval(
    halfWidth: box.width / 2,
    halfHeight: box.height / 2,
    labelEdge: tuning.labelEdge,
  );
  if (count == 0) return HoodSpots(songs: const [], more: null, oval: whole);

  final smallestShare = shares.reduce(math.min);
  final area = shares.fold(0.0, (sum, s) => sum + s * s) * _circleShare;
  var base = math
      .sqrt(tuning.fill * box.width * box.height / area)
      .clamp(tuning.smallestBase, tuning.largestBase);
  late List<Disc> discs;
  for (var tries = 0; tries < _mostShrinks; tries++, base *= _shrink) {
    if (smallestShare * base < leastDiameter) return null;
    discs = _scatter([for (final s in shares) s * base], box, whole, seed, moreLabel, tuning);
    if (_allClear(discs, tuning.leastGap)) break;
  }

  final used = discs
      .map((d) => _reachOf(d, box, tuning.labelEdge))
      .reduce(math.max)
      .clamp(tuning.leastOvalShare, 1.0);
  final spots = [for (final d in discs) (centre: Offset(d.x, d.y), diameter: d.radius * 2)];
  return HoodSpots(
    songs: spots.sublist(0, songCount),
    more: moreLabel == null ? null : spots.last,
    oval: PatchOval(
      halfWidth: box.width / 2 * used,
      halfHeight: box.height / 2 * used,
      labelEdge: tuning.labelEdge,
    ),
  );
}

/// A spiral start, then pushed apart until none are closer than the wanted gap.
List<Disc> _scatter(
  List<double> diameters,
  Size box,
  PatchOval oval,
  int seed,
  Size? moreLabel,
  SpotTuning tuning,
) {
  final random = SeededRandom(seed);
  final stretch = math.sqrt(box.width / box.height);
  final reach = box.shortestSide * _startReach;
  final discs = <Disc>[];
  for (final (i, diameter) in diameters.indexed) {
    final angle = i * _goldenAngle + random.next() * _startWobble;
    final far = reach * math.sqrt((i + 0.4) / diameters.length);
    final label = i == diameters.length - 1 ? moreLabel : null;
    discs.add(
      Disc(
        x: math.cos(angle) * far * stretch,
        y: math.sin(angle) * far / stretch,
        radius: diameter / 2,
        labelWidth: label?.width ?? 0,
        labelHeight: label?.height ?? 0,
      ),
    );
  }
  for (var round = 0; round < _pushRounds; round++) {
    var moved = false;
    for (final (i, p) in discs.indexed) {
      for (final q in discs.skip(i + 1)) {
        final move = moveClear(p, q, tuning.wantedGap);
        if (move == null) continue;
        final length = math.sqrt(move.x * move.x + move.y * move.y);
        final part = 0.5 + _overPush / math.max(length, _overPush);
        p.x -= move.x * part;
        p.y -= move.y * part;
        q.x += move.x * part;
        q.y += move.y * part;
        moved = true;
      }
    }
    for (final d in discs) {
      if (round < _pullRounds) {
        d.x *= _pull;
        d.y *= _pull;
      }
      final back = oval.moveInside(d);
      if (back == null) continue;
      d.x += back.x;
      d.y += back.y;
    }
    if (!moved && round > _pullRounds) break;
  }
  return discs;
}

bool _allClear(List<Disc> discs, double gap) =>
    discs.indexed.every((p) => discs.skip(p.$1 + 1).every((q) => moveClear(p.$2, q, gap) == null));

/// The share of the box's oval that [d] needs, with its words.
double _reachOf(Disc d, Size box, double labelEdge) {
  final button = Offset(
    (d.x.abs() + d.radius) / (box.width / 2),
    (d.y.abs() + d.radius) / (box.height / 2),
  ).distance;
  if (!d.hasLabel) return button;
  final words = Offset(
    (d.x.abs() + d.labelWidth / 2) / (box.width / 2 + labelEdge),
    math.max((d.y + d.radius).abs(), (d.y + d.radius + d.labelHeight).abs()) /
        (box.height / 2 + labelEdge),
  ).distance;
  return math.max(button, words);
}

typedef PlayedSong = ({int id, int plays});

/// Which song gets which spot: the song's id for each spot, the biggest spot first.
///
/// The most played songs show, ties by a fixed hash of the id (by id alone, one album would take
/// them all). They are put into groups by plays, and inside a group a song's spot comes from its
/// id. So one more play moves songs only when a song changes its group. [playing] always gets a
/// spot when it is one of [songs]: the last one if it is not among the most played. [count] is the
/// number of spots, when there are fewer than usual.
List<int> arrangeSongs(
  List<PlayedSong> songs, {
  int? playing,
  int? count,
  SpotTuning tuning = const SpotTuning(),
}) {
  final hashes = {for (final s in songs) s.id: stableHash('${s.id}')};
  int byHash(int a, int b) {
    final order = hashes[a]!.compareTo(hashes[b]!);
    return order != 0 ? order : a.compareTo(b);
  }

  final ranked = [...songs]
    ..sort((a, b) => a.plays != b.plays ? b.plays.compareTo(a.plays) : byHash(a.id, b.id));
  final shown = [for (final s in ranked.take(count ?? tuning.mostSongs)) s.id];
  final spots = <int>[];
  for (var start = 0; start < shown.length; start += tuning.sizeGroup) {
    final group = shown.sublist(start, math.min(start + tuning.sizeGroup, shown.length))..sort();
    final taken = List<int?>.filled(group.length, null);
    for (final id in group) {
      var spot = hashes[id]! % group.length;
      while (taken[spot] != null) {
        spot = (spot + 1) % group.length;
      }
      taken[spot] = id;
    }
    spots.addAll(taken.nonNulls);
  }
  if (playing != null && hashes.containsKey(playing) && !spots.contains(playing)) {
    spots.last = playing;
  }
  return spots;
}

/// The same for a neighbourhood that is open: every song in [spots] that still exists stays where
/// it is, whatever its plays. Only the spots of songs that are gone get new ones.
List<int> keepSpots(
  List<int> spots,
  List<PlayedSong> songs, {
  int? playing,
  SpotTuning tuning = const SpotTuning(),
}) {
  final present = {for (final s in songs) s.id};
  final newOnes = arrangeSongs(
    songs,
    count: spots.length,
    tuning: tuning,
  ).where((id) => !spots.contains(id)).iterator;
  final kept = [
    for (final id in spots)
      if (present.contains(id)) id else if (newOnes.moveNext()) newOnes.current,
  ];
  if (playing != null && present.contains(playing) && !kept.contains(playing)) {
    kept.last = playing;
  }
  return kept;
}
