import 'dart:math' as math;
import 'dart:ui' show Offset, Rect;

import '../../../data/music_map/map_kind.dart';
import '../../../data/music_map/music_map.dart';
import '../layout/stable_random.dart';
import '../layout/town_layout.dart';
import '../layout/town_plots.dart';
import '../map_kind_look.dart';

/// Smoke rises in the biggest neighbourhoods only, from the biggest house if it can be seen there.
const _smokingNeighbourhoods = 3;
const _smallestSmokingHouse = 18.0;

const _windowsPerHouse = 4;
const _litChance = 0.28;
const _eveningChance = 0.70;
const _flickerChance = 0.18;

/// The least a finger can hit.
const _tapSize = 48.0;

enum HouseWindow { lit, evening, dark }

class TownHouse {
  const TownHouse({
    required this.songId,
    required this.box,
    required this.windows,
    required this.flickers,
    required this.smokes,
  });

  /// Whose house it is. It stays that song's while the scene is kept, also when the map changes.
  final int songId;
  final Rect box;

  /// Two in the side wall, then two in the front.
  final List<HouseWindow> windows;

  /// The light in the first window goes out now and then.
  final bool flickers;
  final bool smokes;
}

class Neighbourhood {
  const Neighbourhood({required this.place, required this.houses, required this.shade});

  final TownPlace place;

  /// As in [mapKindShades].
  final int shade;

  /// The far ones first, so that a near house covers the one behind it.
  final List<TownHouse> houses;

  MapKind get kind => place.kind;

  /// The patch, but never smaller than a finger can hit.
  Rect get tapArea => Rect.fromCenter(
    center: place.centre,
    width: math.max(_tapSize, place.radius * 2),
    height: math.max(_tapSize, place.radiusY * 2),
  );
}

/// The town as it is drawn: the layout with its houses' windows. Keep one while only the numbers of
/// songs change, so that the town stays still during an analysis.
class TownScene {
  const TownScene._(this.neighbourhoods, this.layout);

  /// The town on a page of [width], at least [room] high. [signs] has the size of every sign.
  factory TownScene.of(
    MusicMap map, {
    required Map<MapKind, SignRoom> signs,
    required double width,
    required double room,
  }) {
    final layout = layoutTown(
      orders: [
        for (final MapEntry(key: kind, value: songIds) in map.songIdsByKind.entries)
          PlotOrder(
            kind: kind,
            songs: songIds.length,
            sign: signs[kind]!.board,
            numbers: signs[kind]!.numbers,
          ),
      ],
      width: width,
      room: room,
    );
    final smoking = biggestFirst(map).take(_smokingNeighbourhoods).toSet();
    final shades = mapKindShades(map.songIdsByKind.keys);
    Neighbourhood neighbourhood(TownPlace place) => Neighbourhood(
      place: place,
      houses: _houses(place, map.songIdsOf(place.kind), canSmoke: smoking.contains(place.kind)),
      shade: shades[place.kind]!,
    );
    return TownScene._([for (final place in layout.places) neighbourhood(place)], layout);
  }

  final List<Neighbourhood> neighbourhoods;
  final TownLayout layout;

  double get height => layout.height;

  /// The house of a song and where it stands. Null when it has none: only the most played songs of a
  /// neighbourhood have one.
  ({Neighbourhood neighbourhood, TownHouse house})? houseOf(int songId) {
    for (final neighbourhood in neighbourhoods) {
      for (final house in neighbourhood.houses) {
        if (house.songId == songId) return (neighbourhood: neighbourhood, house: house);
      }
    }
    return null;
  }

  /// The neighbourhood a finger at [point] means: the closest one whose patch or tap area it is in.
  /// Null on the grass.
  MapKind? kindAt(Offset point) {
    MapKind? best;
    var bestDistance = double.infinity;
    for (final n in neighbourhoods) {
      final way = point - n.place.centre;
      final area = n.tapArea;
      if (Offset(way.dx / area.width, way.dy / area.height).distance > 0.5) continue;
      final distance = Offset(way.dx / n.place.radius, way.dy / n.place.radiusY).distance;
      if (distance < bestDistance) (best, bestDistance) = (n.kind, distance);
    }
    return best;
  }
}

/// The neighbourhoods on [map], the one with the most songs first.
List<MapKind> biggestFirst(MusicMap map) => map.songIdsByKind.keys.toList()
  ..sort((a, b) {
    final bySongs = map.songIdsOf(b).length.compareTo(map.songIdsOf(a).length);
    return bySongs != 0 ? bySongs : a.compareTo(b);
  });

List<TownHouse> _houses(TownPlace place, List<int> songIds, {required bool canSmoke}) {
  final houses = <TownHouse>[];
  for (final (i, box) in place.houses.indexed) {
    // A song's house looks the same each time the map opens.
    final random = SeededRandom(songIdHash(songIds[i]));
    final flickers = random.next() < _flickerChance;
    HouseWindow window() {
      final chance = random.next();
      if (chance < _litChance) return HouseWindow.lit;
      return chance < _eveningChance ? HouseWindow.evening : HouseWindow.dark;
    }

    houses.add(
      TownHouse(
        songId: songIds[i],
        box: box,
        windows: [for (var w = 0; w < _windowsPerHouse; w++) window()],
        flickers: flickers,
        smokes: canSmoke && i == 0 && box.width > _smallestSmokingHouse,
      ),
    );
  }
  return houses..sort((a, b) => a.box.center.dy.compareTo(b.box.center.dy));
}
