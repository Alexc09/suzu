import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/map_parts_choice.dart';

/// The shipped numbers with another limit. Written out, so that a new number in tuning.json does not
/// change what these tests say.
MusicMapTuning _limit(int most) => MusicMapTuning(
  mostNeighbourhoods: most,
  partFromSongs: 3,
  partFromShare: 0.03,
  partStaysFromSongs: 2,
  partStaysFromShare: 0.02,
  partSwapTimes: 3,
  splitMostNotYetShare: 0.1,
);

List<MapKind> _choose(
  Map<MapKind, int> songs, {
  Iterable<MapKind> saved = const [],
  int notYet = 0,
  int limit = 16,
}) => chooseMapParts(songCounts: songs, notYetCount: notYet, saved: saved, tuning: _limit(limit));

/// The songs per neighbourhood when only [shown] show.
Map<MapKind, int> _town(Map<MapKind, int> songs, List<MapKind> shown) {
  final town = <MapKind, int>{};
  for (final MapEntry(key: kind, value: count) in songs.entries) {
    final place = shown.contains(kind) ? kind : kind.base;
    if (count > 0) town[place] = (town[place] ?? 0) + count;
  }
  return town;
}

/// The other eight kinds, a few songs each.
const _eightSmallKinds = {
  MapKind.calmPiano: 30,
  MapKind.stringsAndOrchestra: 5,
  MapKind.filmAndGame: 10,
  MapKind.ambientAndDrifting: 15,
  MapKind.softBallads: 30,
  MapKind.jazzAndAcoustic: 10,
  MapKind.brightPop: 25,
  MapKind.danceBeats: 15,
};

const _rockLibrary = {
  ..._eightSmallKinds,
  MapKind.loudRock: 40,
  MapKind.indieRock: 140,
  MapKind.heavyMetal: 120,
  MapKind.classicRock: 70,
  MapKind.punk: 60,
  MapKind.alternativeRock: 50,
  MapKind.newWave: 15,
  MapKind.rockAndRoll: 5,
};

const _danceLibrary = {
  MapKind.calmPiano: 20,
  MapKind.filmAndGame: 25,
  MapKind.softBallads: 40,
  MapKind.brightPop: 45,
  MapKind.loudRock: 20,
  MapKind.danceBeats: 65,
  MapKind.hipHop: 120,
  MapKind.house: 90,
  MapKind.trance: 60,
  MapKind.techno: 50,
  MapKind.drumAndBass: 35,
  MapKind.trap: 30,
};

const _smallLibrary = {MapKind.loudRock: 5, MapKind.heavyMetal: 25};

/// 5,000 songs; 7 parts have 150 of them.
const _bigLibrary = {
  MapKind.calmPiano: 400,
  MapKind.stringsAndOrchestra: 300,
  MapKind.filmAndGame: 250,
  MapKind.ambientAndDrifting: 390,
  MapKind.chillout: 60,
  MapKind.softBallads: 250,
  MapKind.rockBallads: 180,
  MapKind.kpopBallads: 100,
  MapKind.jpopBallads: 90,
  MapKind.slowSoulAndRnb: 80,
  MapKind.jazzAndAcoustic: 250,
  MapKind.blues: 100,
  MapKind.folk: 90,
  MapKind.swing: 60,
  MapKind.brightPop: 330,
  MapKind.soulAndRnb: 210,
  MapKind.jpop: 140,
  MapKind.kpop: 120,
  MapKind.funkAndDisco: 100,
  MapKind.danceBeats: 280,
  MapKind.hipHop: 280,
  MapKind.house: 150,
  MapKind.techno: 90,
  MapKind.loudRock: 110,
  MapKind.heavyMetal: 230,
  MapKind.indieRock: 200,
  MapKind.classicRock: 160,
};

/// Much piano and many ballads; Bright pop and Dance beats are small, but have big parts.
const _balladLibrary = {
  MapKind.calmPiano: 170,
  MapKind.stringsAndOrchestra: 30,
  MapKind.filmAndGame: 60,
  MapKind.ambientAndDrifting: 40,
  MapKind.softBallads: 90,
  MapKind.kpopBallads: 30,
  MapKind.jpopBallads: 28,
  MapKind.rockBallads: 12,
  MapKind.jazzAndAcoustic: 40,
  MapKind.brightPop: 5,
  MapKind.jpop: 40,
  MapKind.kpop: 20,
  MapKind.danceBeats: 45,
  MapKind.trance: 20,
  MapKind.loudRock: 30,
};

Map<MapKind, int> _randomLibrary(Random random) => {
  for (final kind in MapKind.values)
    if (random.nextInt(3) > 0) kind: random.nextInt(1 << random.nextInt(10)),
};

void main() {
  group('what shows of a library:', () {
    test('500 rock songs of 640', () {
      expect(_choose(_rockLibrary, limit: 9), isEmpty);
      final at12 = _choose(_rockLibrary, limit: 12);
      expect(at12, [MapKind.heavyMetal, MapKind.indieRock, MapKind.classicRock]);
      expect(_town(_rockLibrary, at12), hasLength(12));
      expect(_town(_rockLibrary, at12)[MapKind.loudRock], 170);
      final at16 = _choose(_rockLibrary);
      expect(at16, [
        MapKind.heavyMetal,
        MapKind.punk,
        MapKind.indieRock,
        MapKind.alternativeRock,
        MapKind.classicRock,
      ]);
      expect(_town(_rockLibrary, at16), hasLength(14));
      expect(_town(_rockLibrary, at16)[MapKind.loudRock], 60);
    });

    test('450 dance songs of 600', () {
      expect(_choose(_danceLibrary, limit: 9), [MapKind.house, MapKind.trance, MapKind.hipHop]);
      final parts = _choose(_danceLibrary);
      expect(parts, [
        MapKind.house,
        MapKind.techno,
        MapKind.trance,
        MapKind.drumAndBass,
        MapKind.trap,
        MapKind.hipHop,
      ]);
      expect(_town(_danceLibrary, parts), hasLength(12));
      expect(_town(_danceLibrary, parts)[MapKind.danceBeats], 65);
    });

    test('30 songs', () {
      expect(_choose(_smallLibrary), [MapKind.heavyMetal]);
    });

    test('5,000 songs of all kinds: the biggest parts of all kinds first', () {
      expect(_bigLibrary.values.reduce((a, b) => a + b), 5000);
      expect(_choose(_bigLibrary, limit: 9), isEmpty);
      expect(_choose(_bigLibrary, limit: 12), [
        MapKind.soulAndRnb,
        MapKind.hipHop,
        MapKind.heavyMetal,
      ]);
      const seven = [
        MapKind.rockBallads,
        MapKind.soulAndRnb,
        MapKind.house,
        MapKind.hipHop,
        MapKind.heavyMetal,
        MapKind.indieRock,
        MapKind.classicRock,
      ];
      expect(_choose(_bigLibrary), seven);
      expect(_town(_bigLibrary, seven), hasLength(16));
      expect(_choose(_bigLibrary, limit: 59), seven);
    });

    test('many ballads: small kinds have parts too', () {
      expect(_choose(_balladLibrary, limit: 9), isEmpty);
      final parts = _choose(_balladLibrary);
      expect(parts, [
        MapKind.kpopBallads,
        MapKind.jpopBallads,
        MapKind.jpop,
        MapKind.kpop,
        MapKind.trance,
      ]);
      expect(_town(_balladLibrary, parts), hasLength(14));
      expect(_town(_balladLibrary, parts)[MapKind.brightPop], 5);
    });
  });

  group('the limits, just reached and just missed:', () {
    /// [metal] songs of Heavy metal among [all] songs on the map.
    List<MapKind> choose(int metal, {required int all, Iterable<MapKind> saved = const []}) =>
        _choose({MapKind.heavyMetal: metal, MapKind.calmPiano: all - metal}, saved: saved);
    const metal = [MapKind.heavyMetal];

    test('a part shows with 3% of the songs on the map, and 3 songs', () {
      for (final (shows, waits, all) in [
        (3, 2, 50),
        (3, 2, 100),
        (20, 19, 640),
        (150, 149, 5000),
      ]) {
        expect(choose(shows, all: all), metal, reason: '$shows of $all');
        expect(choose(waits, all: all), isEmpty, reason: '$waits of $all');
      }
      expect(choose(2, all: 4), isEmpty);
    });

    test('a part stays with 2% of them, and 2 songs', () {
      for (final (stays, goes, all) in [(2, 1, 50), (2, 1, 100), (13, 12, 640), (100, 99, 5000)]) {
        expect(
          choose(stays, all: all, saved: metal),
          metal,
          reason: '$stays of $all',
        );
        expect(
          choose(goes, all: all, saved: metal),
          isEmpty,
          reason: '$goes of $all',
        );
      }
      expect(choose(1, all: 4, saved: metal), isEmpty);
    });

    test('how big its kind is does not matter', () {
      for (final rock in [0, 1, 400]) {
        final songs = {
          MapKind.heavyMetal: 20,
          MapKind.loudRock: rock,
          MapKind.calmPiano: 620 - rock,
        };
        expect(_choose(songs), metal, reason: '$rock other rock songs');
        expect(_choose({...songs, MapKind.heavyMetal: 19, MapKind.opera: 1}), isEmpty);
      }
    });
  });

  group('a kind whose songs are all in parts that show', () {
    test('takes no place', () {
      const songs = {..._eightSmallKinds, MapKind.heavyMetal: 50, MapKind.punk: 40};
      const both = [MapKind.heavyMetal, MapKind.punk];
      expect(_choose(songs, limit: 10), both);
      expect(_town(songs, both), hasLength(10));
      // One of them would leave Loud rock with the other: nine places, as many as both need.
      expect(_choose({...songs, MapKind.punk: 0}, limit: 9), [MapKind.heavyMetal]);
      // One more rock song needs a place of its own.
      expect(_choose({...songs, MapKind.loudRock: 1}, limit: 10), [MapKind.heavyMetal]);
    });

    test('keeps its parts in a full town: without one it would need the place itself', () {
      const songs = {
        ..._eightSmallKinds,
        MapKind.heavyMetal: 10,
        MapKind.kpopBallads: 20,
        MapKind.hipHop: 200,
      };
      // Heavy metal is the smallest, but K-pop ballads is the one that makes room.
      expect(_choose(songs, saved: [MapKind.heavyMetal, MapKind.kpopBallads], limit: 10), [
        MapKind.hipHop,
        MapKind.heavyMetal,
      ]);
      expect(_choose(songs, saved: [MapKind.heavyMetal], limit: 9), [MapKind.heavyMetal]);
    });
  });

  test('nothing changes while more than a tenth of the songs is not analysed', () {
    // 100 songs, of which 90 or 89 are analysed. Punk is saved, but has no songs.
    const saved = [MapKind.punk];
    expect(_choose({MapKind.heavyMetal: 90}, notYet: 10, saved: saved), [MapKind.heavyMetal]);
    expect(_choose({MapKind.heavyMetal: 89}, notYet: 11, saved: saved), saved);
    expect(_choose({MapKind.heavyMetal: 89}, notYet: 11), isEmpty);
    expect(_choose({}, saved: saved), saved);
    expect(_choose({MapKind.loudRock: 0}, saved: saved), saved);
  });

  test('a full town gives the smallest parts back, of equal ones the later', () {
    const songs = {
      ..._eightSmallKinds,
      MapKind.loudRock: 10,
      MapKind.heavyMetal: 25,
      MapKind.punk: 12,
      MapKind.indieRock: 20,
      MapKind.classicRock: 12,
    };
    const saved = [MapKind.classicRock, MapKind.punk, MapKind.indieRock, MapKind.heavyMetal];
    expect(_choose(songs, saved: saved, limit: 13), hasLength(4));
    expect(_choose(songs, saved: saved, limit: 12), [
      MapKind.heavyMetal,
      MapKind.punk,
      MapKind.indieRock,
    ]);
    expect(_choose(songs, saved: saved, limit: 10), [MapKind.heavyMetal]);
    expect(_choose(songs, saved: saved, limit: 9), isEmpty);
  });

  test('a saved part keeps its place from a bigger one that waits', () {
    // Punk alone would not be chosen: Heavy metal, Indie rock and Classic rock are bigger.
    expect(_choose(_rockLibrary, saved: [MapKind.punk], limit: 12), [
      MapKind.heavyMetal,
      MapKind.punk,
      MapKind.indieRock,
    ]);
  });

  group('a swap in a full town', () {
    const small = [MapKind.kpopBallads, MapKind.jpopBallads, MapKind.rockBallads];
    Map<MapKind, int> songs({required int hipHop, int house = 0}) => {
      for (final kind in MapKind.nine) kind: 5,
      MapKind.kpopBallads: 22,
      MapKind.jpopBallads: 20,
      MapKind.rockBallads: 21,
      MapKind.hipHop: hipHop,
      MapKind.house: house,
    };

    List<MapKind> choose(Map<MapKind, int> songs, List<MapKind> saved) =>
        _choose(songs, saved: saved, limit: 12);

    test('needs three times the songs of the smallest part', () {
      expect(choose(songs(hipHop: 60), small), [
        MapKind.kpopBallads,
        MapKind.rockBallads,
        MapKind.hipHop,
      ]);
      expect(choose(songs(hipHop: 59), small), small);
    });

    test('happens for each part that is big enough for it, all at one opening', () {
      final library = songs(hipHop: 400, house: 300);
      final parts = choose(library, small);
      expect(parts, [MapKind.kpopBallads, MapKind.house, MapKind.hipHop]);
      expect(choose(library, parts), parts);
    });

    test('that takes all but one part out of a kind brings that one too', () {
      final library = {
        ...songs(hipHop: 0),
        MapKind.loudRock: 0,
        MapKind.punk: 300,
        MapKind.indieRock: 60,
      };
      // Loud rock's place, in which only Indie rock is left, becomes Indie rock's.
      expect(choose(library, small), [
        MapKind.kpopBallads,
        MapKind.rockBallads,
        MapKind.punk,
        MapKind.indieRock,
      ]);
    });

    test('does not happen when there is no place for any part', () {
      expect(_choose(songs(hipHop: 400), saved: small, limit: 9), isEmpty);
    });
  });

  test('a saved kind, twice the same part and parts without songs do no harm', () {
    const saved = [MapKind.loudRock, MapKind.punk, MapKind.punk, MapKind.opera];
    expect(_choose({MapKind.punk: 12, MapKind.loudRock: 5}, saved: saved), [MapKind.punk]);
  });

  test('any library: any order of the input gives the same town, and so does its own choice', () {
    final random = Random(5);
    for (var round = 0; round < 1000; round++) {
      final songs = _randomLibrary(random);
      final all = songs.values.fold(0, (sum, count) => sum + count);
      final saved = [
        for (final part in MapKind.values)
          if (part.isPart && random.nextInt(4) == 0) part,
      ];
      final limit = 9 + random.nextInt(8);
      final parts = _choose(songs, saved: saved, limit: limit);
      final reason = 'round $round: $songs, saved $saved, limit $limit';
      final shuffled = Map.fromEntries(songs.entries.toList()..shuffle(random));
      expect(
        _choose(shuffled, saved: [...saved]..shuffle(random), limit: limit),
        parts,
        reason: reason,
      );
      expect(
        _choose(songs, saved: parts, limit: limit),
        parts,
        reason: reason,
      );
      expect(_town(songs, parts).length, lessThanOrEqualTo(limit), reason: reason);
      if (all == 0) continue;
      for (final part in MapKind.values.where((kind) => kind.isPart)) {
        final count = songs[part] ?? 0;
        if (parts.contains(part)) {
          expect(count >= 2 && count / all >= 0.02, isTrue, reason: '$part, $reason');
        } else if (count >= 3 && count / all >= 0.03) {
          // It waits only because there is no place.
          expect(
            _town(songs, [...parts, part]).length,
            greaterThan(limit),
            reason: '$part, $reason',
          );
        }
      }
    }
  });
}
