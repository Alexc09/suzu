import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/map_walk.dart';

import 'map_test_kit.dart';

const _piano = MapKind('Classical');
const _jazz = MapKind('Jazz');
const _pop = MapKind('Pop');
const _rock = MapKind('Rock');

/// Made-up songs: the ids of a kind start at 1000 × its place in [nineGenres], most played first.
Map<MapKind, List<int>> _library(Map<MapKind, int> counts) => {
  for (final MapEntry(key: kind, value: count) in counts.entries)
    kind: [for (var i = 0; i < count; i++) nineGenres.indexOf(kind) * 1000 + i],
};

MapWalk? _walk(List<MapKind> stops, Map<MapKind, int> counts) =>
    buildMapWalk(stops, _library(counts), shippedMapTuning);

List<MapKind> _kinds(MapWalk? walk) => [for (final stop in walk!.stops) stop.kind];
List<int> _counts(MapWalk? walk) => [for (final stop in walk!.stops) stop.songIds.length];

void main() {
  test('four stops with enough songs get 15 each', () {
    final walk = _walk([_piano, _jazz, _pop, _jazz], {_piano: 90, _jazz: 90, _pop: 90});
    expect(_kinds(walk), [_piano, _jazz, _pop, _jazz]);
    expect(_counts(walk), [15, 15, 15, 15]);
  });

  test('a small kind shares its 10 songs over its two visits; the others fill up to 25', () {
    final walk = _walk([_piano, _jazz, _pop, _jazz], {_piano: 90, _jazz: 10, _pop: 90});
    expect(_counts(walk), [25, 5, 25, 5]);
    expect(walk!.songIds, hasLength(60));
  });

  test('a revisit goes on with the next most played songs', () {
    final songs = _library({_piano: 90, _jazz: 90});
    final walk = buildMapWalk([_piano, _jazz, _piano], songs, shippedMapTuning)!;
    expect(walk.stops.first.songIds, songs[_piano]!.sublist(0, 20));
    expect(walk.stops.last.songIds, songs[_piano]!.sublist(20, 40));
  });

  test('songs that cannot be shared out evenly go to the first stops: 60 over 7', () {
    final walk = _walk(
      [_piano, _jazz, _piano, _jazz, _piano, _jazz, _piano],
      {_piano: 90, _jazz: 90},
    );
    expect(_counts(walk), [9, 9, 9, 9, 8, 8, 8]);
  });

  test('a small library gives a short walk with all its songs', () {
    final walk = _walk([_piano, _jazz], {_piano: 4, _jazz: 2});
    expect(_counts(walk), [4, 2]);
  });

  test('a kind with one song is one stop; its second visit is left out', () {
    final walk = _walk([_piano, _jazz, _pop, _jazz], {_piano: 90, _jazz: 1, _pop: 90});
    expect(_kinds(walk), [_piano, _jazz, _pop]);
    expect(_counts(walk), [30, 1, 29]);
  });

  test('stops that touch after one was left out become one, with the share of one', () {
    final walk = _walk([_piano, _rock, _piano, _jazz], {_piano: 90, _jazz: 90});
    expect(_kinds(walk), [_piano, _jazz]);
    expect(_counts(walk), [30, 30]);
  });

  test('fewer than two stops are no walk', () {
    expect(_walk([], {_piano: 90}), isNull);
    expect(_walk([_piano], {_piano: 90}), isNull);
    expect(_walk([_piano, _piano], {_piano: 90}), isNull);
    expect(_walk([_piano, _rock, _piano], {_piano: 90}), isNull);
    expect(_walk([_piano, _rock], const {}), isNull);
  });

  test('20 stops get 3 songs each; later stops are ignored', () {
    final counts = {_piano: 90, _jazz: 90};
    final twenty = [for (var i = 0; i < 20; i++) i.isEven ? _piano : _jazz];
    expect(_counts(_walk(twenty, counts)), List.filled(20, 3));
    expect(_counts(_walk([...twenty, _pop, _piano], {...counts, _pop: 90})), List.filled(20, 3));
  });

  test('the key it is saved with holds the stops by name', () {
    final walk = _walk([_piano, _jazz, _piano], {_piano: 9, _jazz: 9});
    expect(walk!.listKey, 'Classical|Jazz|Classical');
  });

  test('any walk: no song twice, at most 60, as many as there are, no equal neighbours', () {
    final random = Random(7);
    for (var round = 0; round < 500; round++) {
      final counts = {for (final kind in nineGenres) kind: random.nextInt(1 << random.nextInt(8))};
      final stops = [for (var i = random.nextInt(30); i >= 0; i--) nineGenres[random.nextInt(9)]];
      final walk = _walk(stops, counts);
      if (walk == null) continue;
      final reason = 'round $round: $stops, $counts';
      final kinds = _kinds(walk);
      final available = kinds.toSet().fold(0, (sum, kind) => sum + counts[kind]!);
      expect(walk.songIds.toSet(), hasLength(walk.songIds.length), reason: reason);
      expect(walk.songIds, hasLength(min(60, available)), reason: reason);
      expect(_counts(walk), everyElement(greaterThan(0)), reason: reason);
      for (var i = 1; i < kinds.length; i++) {
        expect(kinds[i], isNot(kinds[i - 1]), reason: reason);
      }
      for (final stop in walk.stops) {
        expect(
          stop.songIds.map((id) => id ~/ 1000),
          everyElement(nineGenres.indexOf(stop.kind)),
          reason: reason,
        );
      }
    }
  });
}
