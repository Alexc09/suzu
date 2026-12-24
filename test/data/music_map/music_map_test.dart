import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/data/logic/song_facts.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/map_parts_choice.dart';
import 'package:music_player/data/music_map/music_map.dart';

import 'map_test_kit.dart';

void main() {
  MusicMap build(
    Iterable<int> songIds, {
    Map<int, SongFacts> facts = const {},
    Set<int> longMixIds = const {},
    Map<int, int> playCounts = const {},
    Iterable<MapKind>? shownParts = const [],
  }) => buildMusicMap(
    songIds: songIds,
    facts: facts,
    longMixIds: longMixIds,
    playCounts: playCounts,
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
        for (final songIds in map.songIdsByKind.values) ...songIds,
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

  test('without shown parts every song is in its genre; every part shown splits those', () {
    final (:map, :ids, :facts, :mixes) = library(5000);
    expect(map.songIdsByKind.keys.toSet(), {
      MapKind.other,
      for (final genre in MapKind.genres) MapKind(genre),
    });
    final split = build(ids, facts: facts, longMixIds: mixes, shownParts: null);
    expect(split.songIdsByKind.keys, [...split.songIdsByKind.keys]..sort());
    for (final MapEntry(key: kind, value: songIds) in split.songIdsByKind.entries) {
      expect(songIds.map((id) => MapKind.ofStyle(facts[id]!.aiTopStyle)), everyElement(kind));
      expect(map.songIdsOf(kind.base), containsAll(songIds));
    }
    expect(split.onMapCount, map.onMapCount);
    expect(split.notYetSongIds, map.notYetSongIds);
    expect(split.mixSongIds, map.mixSongIds);
  });

  /// Songs from id 1 on: so many of each style.
  Map<int, SongFacts> songsOf(Map<String?, int> styles) {
    var id = 0;
    return {
      for (final MapEntry(key: style, value: count) in styles.entries)
        for (var i = 0; i < count; i++) ++id: mapFacts(songId: id, style: style),
    };
  }

  /// The songs per place when the map opens for the first time.
  Map<String, int> town(Map<int, SongFacts> facts) {
    Map<MapKind, int> counts(Iterable<MapKind>? parts) => {
      for (final MapEntry(key: kind, value: songIds) in build(
        facts.keys,
        facts: facts,
        shownParts: parts,
      ).songIdsByKind.entries)
        kind: songIds.length,
    };
    final parts = chooseMapParts(
      songCounts: counts(null),
      notYetCount: 0,
      saved: const [],
      tuning: shippedMapTuning,
    );
    return counts(parts).map((kind, songs) => MapEntry(kind.name, songs));
  }

  test('a style has a place from 3% on; the rest is with its genre, also a single song', () {
    for (final (all, enough) in [(50, 3), (640, 20), (5000, 150)]) {
      Map<int, SongFacts> songs(int jpop) => songsOf({
        'Pop---J-pop': jpop,
        'Pop---Europop': 1,
        'Jazz---Bop': 1,
        'Rock---Punk': all - jpop - 2,
      });
      expect(town(songs(enough)), {
        'Jazz': 1,
        'Pop': 1,
        'Pop---J-pop': enough,
        'Rock---Punk': all - enough - 2,
      });
      expect(town(songs(enough - 1)), {'Jazz': 1, 'Pop': enough, 'Rock---Punk': all - enough - 1});
    }
  });

  test('songs without a style and Non-Music are one place, "Other music", never split', () {
    expect(town(songsOf({null: 20, 'Non-Music---Poetry': 30, 'Pop---J-pop': 50})), {
      'Other music': 50,
      'Pop---J-pop': 50,
    });
  });

  test('a full town has 24 places: every genre with songs left, then the biggest styles', () {
    final genres = MapKind.genres.take(12);
    List<String> stylesOf(String genre) =>
        allStyles.where((style) => MapKind(style).genre == genre).toList();
    final big = [for (final genre in genres) ...stylesOf(genre).take(2)].take(20).toList();
    final styles = {
      for (final genre in genres) stylesOf(genre).last: 1,
      for (final (i, style) in big.indexed) style: 100 + i,
    };
    expect(town(songsOf(styles)).keys.toSet(), {...genres, ...big.skip(8)});
  });

  test('the style the user sets places the song', () {
    final facts = songsOf({'Pop---J-pop': 5, 'Rock---Punk': 5});
    SongFacts fixed(int id, Set<String> styles) =>
        mapFacts(songId: id, style: 'Pop---J-pop', styles: styles, fixedFields: {LabelField.style});
    facts[1] = fixed(1, {'Rock---Punk'});
    expect(town(facts), {'Pop---J-pop': 4, 'Rock---Punk': 6});
    facts[2] = fixed(2, {});
    expect(town(facts), {'Other music': 1, 'Pop---J-pop': 3, 'Rock---Punk': 6});
  });

  test('a library of one style is one neighbourhood', () {
    final ids = [for (var id = 1; id <= 50; id++) id];
    final map = build(ids, facts: pop(ids));
    expect(map.songIdsByKind.keys, [MapKind('Pop')]);
    expect(map.songIdsOf(MapKind('Pop')), hasLength(50));
    expect(map.songIdsOf(MapKind('Rock')), isEmpty);
  });

  test('most played first, whatever order the songs come in', () {
    final ids = [1, 2, 3, 4, 5, 6];
    final plays = {2: 9, 5: 3};
    final order = build(ids, facts: pop(ids), playCounts: plays).songIdsOf(MapKind('Pop'));
    expect(order.take(2), [2, 5]);
    expect(
      build(ids.reversed, facts: pop(ids), playCounts: plays).songIdsOf(MapKind('Pop')),
      order,
    );
  });

  test('without plays the first songs are not one album', () {
    // Albums of 10 songs in a row.
    final ids = [for (var id = 1; id <= 200; id++) id];
    final first = build(ids, facts: pop(ids)).songIdsOf(MapKind('Pop')).take(24);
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

  test('the numbers per genre of a made-up library of 5,000 songs', () {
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
    expect(map.songIdsByKind.keys, hasLength(MapKind.genres.length + 1));
  });
}
