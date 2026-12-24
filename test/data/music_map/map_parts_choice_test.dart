import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/map_parts_choice.dart';

/// The shipped numbers with another limit. Written out, so that a new number in tuning.json does not
/// change what these tests say.
MusicMapTuning _limit(int most) => MusicMapTuning(
  mostNeighbourhoods: most,
  splitFromSongs: 60,
  splitFromShare: 0.15,
  splitAlwaysFromSongs: 200,
  partFromSongs: 20,
  partFromShare: 0.1,
  partStaysFromSongs: 10,
  partSwapTimes: 3,
  splitMostNotYetShare: 0.1,
);

List<MapKind> _choose(
  Map<MapKind, int> songs, {
  Iterable<MapKind> saved = const [],
  int notYet = 0,
  int limit = 12,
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

/// 5,000 songs; 18 parts are big enough.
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

/// Much piano and many ballads; Bright pop and Dance beats have 60 songs, but not 15% of them.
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
  group('what a library splits into:', () {
    test('500 rock songs of 640', () {
      expect(_choose(_rockLibrary, limit: 9), isEmpty);
      final at12 = _choose(_rockLibrary);
      expect(at12, [MapKind.heavyMetal, MapKind.indieRock, MapKind.classicRock]);
      final town = _town(_rockLibrary, at12);
      expect(town, hasLength(12));
      expect(town[MapKind.loudRock], 170);
      final at16 = _choose(_rockLibrary, limit: 16);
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

    test('450 dance songs of 600: parts under a tenth of the kind wait', () {
      const four = [MapKind.house, MapKind.techno, MapKind.trance, MapKind.hipHop];
      expect(_choose(_danceLibrary, limit: 9), [MapKind.house, MapKind.trance, MapKind.hipHop]);
      for (final limit in [12, 16]) {
        expect(_choose(_danceLibrary, limit: limit), four);
      }
      expect(_town(_danceLibrary, four), hasLength(10));
      expect(_town(_danceLibrary, four)[MapKind.danceBeats], 130);
    });

    test('30 songs do not split', () {
      for (final limit in [9, 12, 16]) {
        expect(_choose(_smallLibrary, limit: limit), isEmpty);
      }
    });

    test('5,000 songs of all kinds: the biggest parts of all kinds first', () {
      expect(_bigLibrary.values.reduce((a, b) => a + b), 5000);
      expect(_choose(_bigLibrary, limit: 9), isEmpty);
      final at12 = _choose(_bigLibrary);
      expect(at12, [MapKind.soulAndRnb, MapKind.hipHop, MapKind.heavyMetal]);
      expect(_town(_bigLibrary, at12)[MapKind.softBallads], 700);
      expect(_town(_bigLibrary, at12)[MapKind.brightPop], 690);
      expect(_choose(_bigLibrary, limit: 16), [
        MapKind.rockBallads,
        MapKind.soulAndRnb,
        MapKind.house,
        MapKind.hipHop,
        MapKind.heavyMetal,
        MapKind.indieRock,
        MapKind.classicRock,
      ]);
      // Nine kinds and all that are big enough.
      expect(_choose(_bigLibrary, limit: 59), hasLength(18));
    });

    test('many ballads: only the kind with 15% of the songs splits', () {
      expect(_choose(_balladLibrary, limit: 9), isEmpty);
      for (final limit in [12, 16]) {
        final parts = _choose(_balladLibrary, limit: limit);
        expect(parts, [MapKind.kpopBallads, MapKind.jpopBallads]);
        expect(_town(_balladLibrary, parts), hasLength(11));
        expect(_town(_balladLibrary, parts)[MapKind.softBallads], 102);
      }
    });
  });

  group('the limits, just reached and just missed:', () {
    // [rest] more songs elsewhere, so that Loud rock has the share that is meant.
    List<MapKind> metal(int metal, {required int rock, int rest = 0}) => _choose({
      MapKind.heavyMetal: metal,
      MapKind.loudRock: rock - metal,
      MapKind.calmPiano: rest,
    });

    test('a kind of 60 songs', () {
      expect(metal(30, rock: 60), [MapKind.heavyMetal]);
      expect(metal(30, rock: 59), isEmpty);
    });

    test('15% of the songs, or 200', () {
      expect(metal(30, rock: 150, rest: 850), [MapKind.heavyMetal]);
      expect(metal(30, rock: 150, rest: 851), isEmpty);
      expect(metal(30, rock: 200, rest: 9000), [MapKind.heavyMetal]);
      expect(metal(30, rock: 199, rest: 9000), isEmpty);
    });

    test('a part of 20 songs and a tenth of its kind', () {
      expect(metal(20, rock: 100), [MapKind.heavyMetal]);
      expect(metal(19, rock: 100), isEmpty);
      expect(metal(30, rock: 300), [MapKind.heavyMetal]);
      expect(metal(30, rock: 301), isEmpty);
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

  test('a part stays at 10 songs and goes at 9, however small its kind is', () {
    const saved = [MapKind.heavyMetal];
    expect(_choose({MapKind.heavyMetal: 10, MapKind.calmPiano: 900}, saved: saved), saved);
    expect(_choose({MapKind.heavyMetal: 9, MapKind.calmPiano: 900}, saved: saved), isEmpty);
    expect(_choose({MapKind.heavyMetal: 10, MapKind.loudRock: 900}, saved: saved), saved);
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
    expect(_choose(songs, saved: saved), [MapKind.heavyMetal, MapKind.punk, MapKind.indieRock]);
    expect(_choose(songs, saved: saved, limit: 10), [MapKind.heavyMetal]);
    expect(_choose(songs, saved: saved, limit: 9), isEmpty);
  });

  test('a saved part keeps its place from a bigger one that waits', () {
    // Punk alone would not be chosen: Heavy metal, Indie rock and Classic rock are bigger.
    expect(_choose(_rockLibrary, saved: [MapKind.punk]), [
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

    test('needs three times the songs of the smallest part', () {
      expect(_choose(songs(hipHop: 60), saved: small), [
        MapKind.kpopBallads,
        MapKind.rockBallads,
        MapKind.hipHop,
      ]);
      expect(_choose(songs(hipHop: 59), saved: small), small);
    });

    test('happens once per opening', () {
      final library = songs(hipHop: 400, house: 300);
      final first = _choose(library, saved: small);
      expect(first, [MapKind.kpopBallads, MapKind.rockBallads, MapKind.hipHop]);
      final second = _choose(library, saved: first);
      expect(second, [MapKind.kpopBallads, MapKind.house, MapKind.hipHop]);
      expect(_choose(library, saved: second), second);
    });

    test('does not happen when there is no place for any part', () {
      expect(_choose(songs(hipHop: 400), saved: small, limit: 9), isEmpty);
    });
  });

  test('a saved kind, twice the same part and parts without songs do no harm', () {
    const saved = [MapKind.loudRock, MapKind.punk, MapKind.punk, MapKind.opera];
    expect(_choose({MapKind.punk: 12, MapKind.loudRock: 5}, saved: saved), [MapKind.punk]);
  });

  test('any library: the order of the input does not matter, and the town never gets too full', () {
    final random = Random(5);
    for (var round = 0; round < 200; round++) {
      final songs = _randomLibrary(random);
      final saved = [
        for (final part in MapKind.values)
          if (part.isPart && random.nextInt(6) == 0) part,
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
      expect(_town(songs, parts).length, lessThanOrEqualTo(limit), reason: reason);
      expect(parts.every((part) => part.isPart && songs[part]! >= 10), isTrue, reason: reason);
    }
  });

  test(
    'any library: choosing again changes nothing; an old choice settles, one swap at a time',
    () {
      final random = Random(6);
      for (var round = 0; round < 200; round++) {
        final songs = _randomLibrary(random);
        final limit = 9 + random.nextInt(8);
        final fresh = _choose(songs, limit: limit);
        expect(
          _choose(songs, saved: fresh, limit: limit),
          fresh,
          reason: 'round $round: $songs',
        );

        var parts = _choose(
          songs,
          saved: MapKind.values.where((kind) => kind.isPart && random.nextBool()),
          limit: limit,
        );
        var openings = 0;
        while (true) {
          final next = _choose(songs, saved: parts, limit: limit);
          if (next.toString() == parts.toString()) break;
          expect(next.toSet().difference(parts.toSet()), hasLength(1), reason: 'round $round');
          expect(next, hasLength(parts.length), reason: 'round $round');
          expect(++openings, lessThan(50), reason: 'round $round never settles');
          parts = next;
        }
      }
    },
  );
}
