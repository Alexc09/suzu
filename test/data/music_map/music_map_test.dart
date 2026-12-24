import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/logic/song_facts.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/map_kind_rules.dart';
import 'package:music_player/data/music_map/music_map.dart';

import 'map_test_kit.dart';

void main() {
  MusicMap build(
    Iterable<int> songIds, {
    Map<int, SongFacts> facts = const {},
    Set<int> longMixIds = const {},
    Map<int, int> playCounts = const {},
    Iterable<MapKind> shownParts = const [],
  }) => buildMusicMap(
    songIds: songIds,
    facts: facts,
    longMixIds: longMixIds,
    playCounts: playCounts,
    tuning: shippedMapTuning,
    shownParts: shownParts,
  );

  Map<int, SongFacts> pop(Iterable<int> ids) => {
    for (final id in ids) id: mapFacts(songId: id, style: 'Pop---J-pop', isSung: true),
  };

  /// Four of five songs analysed, one in 40 a long mix.
  ({MusicMap map, List<int> ids, Map<int, SongFacts> facts, Set<int> mixes}) library(int count) {
    final random = Random(count);
    final ids = [for (var id = 1; id <= count; id++) id];
    final facts = computeLibraryFacts(
      [
        for (final song in randomGuesses(count, random))
          if (song.songId % 5 != 0) song,
      ],
      const [],
      labelTuning: const LabelTuning(),
      tagTuning: const SongTagTuning(),
    ).factsBySongId;
    // Every 40th song: not analysed, as it is a fifth one too.
    final mixes = {
      for (final id in ids)
        if (id % 40 == 0) id,
    };
    final playCounts = {
      for (final id in ids)
        if (random.nextBool()) id: random.nextInt(50) + 1,
    };
    return (
      map: build(ids, facts: facts, longMixIds: mixes, playCounts: playCounts),
      ids: ids,
      facts: facts,
      mixes: mixes,
    );
  }

  for (final count in [0, 1, 30, 5000]) {
    test('$count songs: each is in one place, and the three counts add up', () {
      final (:map, :ids, :facts, :mixes) = library(count);
      final placed = [
        for (final kind in MapKind.values) ...map.songIdsOf(kind),
        ...map.notYetSongIds,
        ...map.mixSongIds,
      ];
      expect(placed..sort(), ids);
      expect(map.onMapCount, facts.length);
      expect(map.mixSongIds.toSet(), mixes);
      expect(map.notYetSongIds, hasLength(count - facts.length - mixes.length));
      expect(map.mappableCount, count - mixes.length);
      expect(map.songIdsByKind.values, everyElement(isNotEmpty));
    });
  }

  test('without shown parts every song is in one of the nine; every part shown splits those', () {
    final (:map, :ids, :facts, :mixes) = library(5000);
    expect(map.songIdsByKind.keys, everyElement(isIn(MapKind.nine)));
    for (final MapEntry(key: kind, value: songIds) in map.songIdsByKind.entries) {
      expect(songIds.map((id) => mapKindOf(facts[id]!, shippedMapTuning)), everyElement(kind));
    }

    final split = build(ids, facts: facts, longMixIds: mixes, shownParts: MapKind.values);
    expect(split.songIdsByKind.keys.where((kind) => kind.isPart), hasLength(greaterThan(40)));
    for (final kind in MapKind.nine) {
      final inPlaces = [
        for (final MapEntry(key: place, value: songIds) in split.songIdsByKind.entries)
          if (place.base == kind) ...songIds,
      ];
      expect(inPlaces, unorderedEquals(map.songIdsOf(kind)), reason: kind.name);
    }
    expect(split.notYetSongIds, map.notYetSongIds);
    expect(split.mixSongIds, map.mixSongIds);
  });

  test('songs of a part that does not show are in its kind; the nine come first', () {
    final facts = {
      ...pop([1, 2, 3]),
      4: mapFacts(songId: 4, style: 'Pop---K-pop', isSung: true),
      5: mapFacts(songId: 5, style: 'Pop---Europop', isSung: true),
      6: mapFacts(songId: 6, style: 'Rock---Punk', isSung: true),
    };
    final map = build(
      facts.keys,
      facts: facts,
      playCounts: {3: 9},
      shownParts: [MapKind.jpop, MapKind.reggae],
    );
    expect(map.songIdsByKind.keys.last, MapKind.jpop);
    expect(map.songIdsByKind.keys, isNot(contains(MapKind.reggae)));
    expect(map.songIdsOf(MapKind.jpop), unorderedEquals([1, 2, 3]));
    expect(map.songIdsOf(MapKind.jpop).first, 3);
    expect(map.songIdsOf(MapKind.jpop.base), containsAll([4, 5]));
    expect(map.onMapCount, 6);
  });

  test('a library of one style is one neighbourhood', () {
    final ids = [for (var id = 1; id <= 50; id++) id];
    final map = build(ids, facts: pop(ids));
    expect(map.songIdsByKind.keys, [MapKind.brightPop]);
    expect(map.songIdsOf(MapKind.brightPop), hasLength(50));
    expect(map.songIdsOf(MapKind.loudRock), isEmpty);
  });

  test('most played first, whatever order the songs come in', () {
    final ids = [1, 2, 3, 4, 5, 6];
    final plays = {2: 9, 5: 3};
    final order = build(ids, facts: pop(ids), playCounts: plays).songIdsOf(MapKind.brightPop);
    expect(order.take(2), [2, 5]);
    expect(
      build(ids.reversed, facts: pop(ids), playCounts: plays).songIdsOf(MapKind.brightPop),
      order,
    );
  });

  test('without plays the first songs are not one album', () {
    // Albums of 10 songs in a row.
    final ids = [for (var id = 1; id <= 200; id++) id];
    final first = build(ids, facts: pop(ids)).songIdsOf(MapKind.brightPop).take(24);
    final songsPerAlbum = <int, int>{};
    for (final id in first) {
      songsPerAlbum[(id - 1) ~/ 10] = (songsPerAlbum[(id - 1) ~/ 10] ?? 0) + 1;
    }
    expect(songsPerAlbum.values.reduce(max), lessThanOrEqualTo(5));
    expect(songsPerAlbum.length, greaterThanOrEqualTo(10));
  });

  test('the order of ties is the same in every run of the app', () {
    // FNV-1a of the bytes 01 00 00 00 and 02 01 00 00, worked out apart from this code.
    expect([songIdHash(1), songIdHash(258)], [4218009092, 2902966252]);
  });

  test('facts say whether an analysed song is a mix; the list of long files the others', () {
    final facts = {
      1: mapFacts(songId: 1, style: 'Pop---J-pop', isMix: true),
      2: mapFacts(songId: 2, style: 'Pop---J-pop'), // The user said "one piece" a moment ago.
    };
    final map = build([1, 2, 3], facts: facts, longMixIds: {2, 3});
    expect(map.mixSongIds, [1, 3]);
    expect(map.onMapCount, 1);
  });

  test('facts of a song that is not in the library any more are left out', () {
    final map = build([1], facts: pop([1, 2]), longMixIds: {3});
    expect(map.onMapCount, 1);
    expect(map.mixSongIds, isEmpty);
  });

  test('two maps with the same songs are equal; another order is another map', () {
    final a = library(300).map, b = library(300).map;
    expect(a, b);
    expect(a.hashCode, b.hashCode);
    final ids = [1, 2];
    expect(
      build(ids, facts: pop(ids), playCounts: {1: 2}),
      isNot(build(ids, facts: pop(ids), playCounts: {2: 2})),
    );
  });

  test('the numbers per kind of a made-up library of 5,000 songs', () {
    final (:map, ids: _, :facts, mixes: _) = library(5000);
    final lines = [
      for (final MapEntry(key: kind, value: ids) in map.songIdsByKind.entries)
        '${kind.name}: ${ids.length} (${(100 * ids.length / map.onMapCount).toStringAsFixed(1)}%)',
      'not yet: ${map.notYetSongIds.length}, long mixes: ${map.mixSongIds.length}',
    ];
    printOnFailure(lines.join('\n'));
    if (const bool.fromEnvironment('MAP_NUMBERS')) {
      final watch = Stopwatch()..start();
      for (var i = 0; i < 20; i++) {
        build([for (var id = 1; id <= 5000; id++) id], facts: facts);
      }
      // ignore: avoid_print
      print('${lines.join('\n')}\none build: ${watch.elapsedMilliseconds / 20} ms');
    }
    expect(map.songIdsByKind.keys, MapKind.nine);
  });
}
