import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/map_parts_choice.dart';
import 'package:music_player/data/music_map/music_map.dart';

import 'map_test_kit.dart';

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
final _eightSmallKinds = {
  MapKind('Classical'): 30,
  MapKind('Blues'): 5,
  MapKind('Stage & Screen'): 10,
  MapKind('Folk, World, & Country'): 15,
  MapKind('Latin'): 30,
  MapKind('Jazz'): 10,
  MapKind('Pop'): 25,
  MapKind('Electronic'): 15,
};

final _rockLibrary = {
  ..._eightSmallKinds,
  MapKind('Rock'): 40,
  MapKind('Rock---Indie Rock'): 140,
  MapKind('Rock---Heavy Metal'): 120,
  MapKind('Rock---Classic Rock'): 70,
  MapKind('Rock---Punk'): 60,
  MapKind('Rock---Alternative Rock'): 50,
  MapKind('Rock---New Wave'): 15,
  MapKind('Rock---Rock & Roll'): 5,
};

final _danceLibrary = {
  MapKind('Classical'): 20,
  MapKind('Stage & Screen'): 25,
  MapKind('Latin'): 40,
  MapKind('Pop'): 45,
  MapKind('Rock'): 20,
  MapKind('Electronic'): 65,
  MapKind('Electronic---Hip Hop'): 120,
  MapKind('Electronic---House'): 90,
  MapKind('Electronic---Trance'): 60,
  MapKind('Electronic---Techno'): 50,
  MapKind('Electronic---Drum n Bass'): 35,
  MapKind('Electronic---Trip Hop'): 30,
};

final _smallLibrary = {MapKind('Rock'): 5, MapKind('Rock---Heavy Metal'): 25};

/// 5,000 songs; 7 parts have 150 of them.
final _bigLibrary = {
  MapKind('Classical'): 400,
  MapKind('Blues'): 300,
  MapKind('Stage & Screen'): 250,
  MapKind('Folk, World, & Country'): 390,
  MapKind('Folk, World, & Country---Celtic'): 60,
  MapKind('Latin'): 250,
  MapKind('Latin---Samba'): 180,
  MapKind('Latin---Salsa'): 100,
  MapKind('Latin---Tango'): 90,
  MapKind('Latin---Bolero'): 80,
  MapKind('Jazz'): 250,
  MapKind('Jazz---Bop'): 100,
  MapKind('Jazz---Fusion'): 90,
  MapKind('Jazz---Swing'): 60,
  MapKind('Pop'): 330,
  MapKind('Pop---Ballad'): 210,
  MapKind('Pop---J-pop'): 140,
  MapKind('Pop---K-pop'): 120,
  MapKind('Pop---Chanson'): 100,
  MapKind('Electronic'): 280,
  MapKind('Electronic---Hip Hop'): 280,
  MapKind('Electronic---House'): 150,
  MapKind('Electronic---Techno'): 90,
  MapKind('Rock'): 110,
  MapKind('Rock---Heavy Metal'): 230,
  MapKind('Rock---Indie Rock'): 200,
  MapKind('Rock---Classic Rock'): 160,
};

/// Much piano and many ballads; Pop and Dance beats are small, but have big parts.
final _balladLibrary = {
  MapKind('Classical'): 170,
  MapKind('Blues'): 30,
  MapKind('Stage & Screen'): 60,
  MapKind('Folk, World, & Country'): 40,
  MapKind('Latin'): 90,
  MapKind('Latin---Salsa'): 30,
  MapKind('Latin---Tango'): 28,
  MapKind('Latin---Samba'): 12,
  MapKind('Jazz'): 40,
  MapKind('Pop'): 5,
  MapKind('Pop---J-pop'): 40,
  MapKind('Pop---K-pop'): 20,
  MapKind('Electronic'): 45,
  MapKind('Electronic---Trance'): 20,
  MapKind('Rock'): 30,
};

/// Nine genres and every seventh style.
final _manyKinds = [
  ...nineGenres,
  for (final (i, style) in allStyles.indexed)
    if (i % 7 == 0 && nineGenres.contains(MapKind(style).base)) MapKind(style),
];

Map<MapKind, int> _randomLibrary(Random random) => {
  for (final kind in _manyKinds)
    if (random.nextInt(3) > 0) kind: random.nextInt(1 << random.nextInt(10)),
};

void main() {
  group('what shows of a library:', () {
    test('500 rock songs of 640', () {
      expect(_choose(_rockLibrary, limit: 9), isEmpty);
      final at12 = _choose(_rockLibrary, limit: 12);
      expect(at12, [
        MapKind('Rock---Classic Rock'),
        MapKind('Rock---Heavy Metal'),
        MapKind('Rock---Indie Rock'),
      ]);
      expect(_town(_rockLibrary, at12), hasLength(12));
      expect(_town(_rockLibrary, at12)[MapKind('Rock')], 170);
      final at16 = _choose(_rockLibrary);
      expect(at16, [
        MapKind('Rock---Alternative Rock'),
        MapKind('Rock---Classic Rock'),
        MapKind('Rock---Heavy Metal'),
        MapKind('Rock---Indie Rock'),
        MapKind('Rock---Punk'),
      ]);
      expect(_town(_rockLibrary, at16), hasLength(14));
      expect(_town(_rockLibrary, at16)[MapKind('Rock')], 60);
    });

    test('450 dance songs of 600', () {
      expect(_choose(_danceLibrary, limit: 9), [
        MapKind('Electronic---Hip Hop'),
        MapKind('Electronic---House'),
        MapKind('Electronic---Trance'),
      ]);
      final parts = _choose(_danceLibrary);
      expect(parts, [
        MapKind('Electronic---Drum n Bass'),
        MapKind('Electronic---Hip Hop'),
        MapKind('Electronic---House'),
        MapKind('Electronic---Techno'),
        MapKind('Electronic---Trance'),
        MapKind('Electronic---Trip Hop'),
      ]);
      expect(_town(_danceLibrary, parts), hasLength(12));
      expect(_town(_danceLibrary, parts)[MapKind('Electronic')], 65);
    });

    test('30 songs', () {
      expect(_choose(_smallLibrary), [MapKind('Rock---Heavy Metal')]);
    });

    test('5,000 songs of all kinds: the biggest parts of all kinds first', () {
      expect(_bigLibrary.values.reduce((a, b) => a + b), 5000);
      expect(_choose(_bigLibrary, limit: 9), isEmpty);
      expect(_choose(_bigLibrary, limit: 12), [
        MapKind('Electronic---Hip Hop'),
        MapKind('Pop---Ballad'),
        MapKind('Rock---Heavy Metal'),
      ]);
      const seven = [
        MapKind('Electronic---Hip Hop'),
        MapKind('Electronic---House'),
        MapKind('Latin---Samba'),
        MapKind('Pop---Ballad'),
        MapKind('Rock---Classic Rock'),
        MapKind('Rock---Heavy Metal'),
        MapKind('Rock---Indie Rock'),
      ];
      expect(_choose(_bigLibrary), seven);
      expect(_town(_bigLibrary, seven), hasLength(16));
      expect(_choose(_bigLibrary, limit: 59), seven);
    });

    test('many ballads: small kinds have parts too', () {
      expect(_choose(_balladLibrary, limit: 9), isEmpty);
      final parts = _choose(_balladLibrary);
      expect(parts, [
        MapKind('Electronic---Trance'),
        MapKind('Latin---Salsa'),
        MapKind('Latin---Tango'),
        MapKind('Pop---J-pop'),
        MapKind('Pop---K-pop'),
      ]);
      expect(_town(_balladLibrary, parts), hasLength(14));
      expect(_town(_balladLibrary, parts)[MapKind('Pop')], 5);
    });
  });

  group('the limits, just reached and just missed:', () {
    /// [metal] songs of Heavy metal among [all] songs on the map.
    List<MapKind> choose(int metal, {required int all, Iterable<MapKind> saved = const []}) =>
        _choose({
          MapKind('Rock---Heavy Metal'): metal,
          MapKind('Classical'): all - metal,
        }, saved: saved);
    const metal = [MapKind('Rock---Heavy Metal')];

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
          MapKind('Rock---Heavy Metal'): 20,
          MapKind('Rock'): rock,
          MapKind('Classical'): 620 - rock,
        };
        expect(_choose(songs), metal, reason: '$rock other rock songs');
        expect(
          _choose({
            ...songs,
            MapKind('Rock---Heavy Metal'): 19,
            MapKind('Blues---Boogie Woogie'): 1,
          }),
          isEmpty,
        );
      }
    });
  });

  group('a style named as its genre has no place, its songs are with the genre:', () {
    const classical = MapKind('Classical');
    const sameName = MapKind('Classical---Classical');
    const baroque = MapKind('Classical---Baroque');
    const songsPerStyle = {
      'Classical---Classical': 200,
      'Classical---Baroque': 100,
      'Classical---Opera': 10,
      'Rock---Punk': 390,
      'Pop---J-pop': 300,
    };

    MusicMap town({required Iterable<MapKind>? shownParts}) {
      final songs = [
        for (final MapEntry(key: style, value: count) in songsPerStyle.entries)
          for (var i = 0; i < count; i++) style,
      ];
      return buildMusicMap(
        songIds: [for (var id = 1; id <= songs.length; id++) id],
        facts: {
          for (final (i, style) in songs.indexed) i + 1: mapFacts(songId: i + 1, style: style),
        },
        longMixIds: const {},
        playCounts: const {},
        shownParts: shownParts,
      );
    }

    for (final (moment, saved) in [
      ('at the first opening', const <MapKind>[]),
      ('when it was saved earlier', const [baroque, sameName]),
    ]) {
      test('20% of 1000 songs, $moment', () {
        final counts = town(
          shownParts: null,
        ).songIdsByKind.map((kind, ids) => MapEntry(kind, ids.length));
        final parts = _choose(counts, saved: saved);
        expect(parts, const [baroque, MapKind('Pop---J-pop'), MapKind('Rock---Punk')]);
        final map = town(shownParts: parts);
        expect(map.onMapCount, 1000);
        expect(map.songIdsByKind.keys, [classical, ...parts]);
        expect(map.songIdsOf(classical), hasLength(210));
      });
    }

    test('also when it was saved and nothing can be chosen yet', () {
      expect(_choose({classical: 10}, notYet: 90, saved: const [baroque, sameName]), [baroque]);
      expect(town(shownParts: const [sameName]).songIdsByKind.keys, isNot(contains(sameName)));
    });

    test('whatever counts it is given', () {
      expect(_choose({sameName: 20, classical: 80}), isEmpty);
    });
  });

  group('a kind whose songs are all in parts that show', () {
    test('takes no place', () {
      final songs = {
        ..._eightSmallKinds,
        MapKind('Rock---Heavy Metal'): 50,
        MapKind('Rock---Punk'): 40,
      };
      const both = [MapKind('Rock---Heavy Metal'), MapKind('Rock---Punk')];
      expect(_choose(songs, limit: 10), both);
      expect(_town(songs, both), hasLength(10));
      // One of them would leave Rock with the other: nine places, as many as both need.
      expect(_choose({...songs, MapKind('Rock---Punk'): 0}, limit: 9), [
        MapKind('Rock---Heavy Metal'),
      ]);
      // One more rock song needs a place of its own.
      expect(_choose({...songs, MapKind('Rock'): 1}, limit: 10), [MapKind('Rock---Heavy Metal')]);
    });

    test('keeps its parts in a full town: without one it would need the place itself', () {
      final songs = {
        ..._eightSmallKinds,
        MapKind('Rock---Heavy Metal'): 10,
        MapKind('Latin---Salsa'): 20,
        MapKind('Electronic---Hip Hop'): 200,
      };
      // Heavy metal is the smallest, but K-pop ballads is the one that makes room.
      expect(
        _choose(songs, saved: [MapKind('Latin---Salsa'), MapKind('Rock---Heavy Metal')], limit: 10),
        [MapKind('Electronic---Hip Hop'), MapKind('Rock---Heavy Metal')],
      );
      expect(_choose(songs, saved: [MapKind('Rock---Heavy Metal')], limit: 9), [
        MapKind('Rock---Heavy Metal'),
      ]);
    });
  });

  test('nothing changes while more than a tenth of the songs is not analysed', () {
    // 100 songs, of which 90 or 89 are analysed. Punk is saved, but has no songs.
    const saved = [MapKind('Rock---Punk')];
    expect(_choose({MapKind('Rock---Heavy Metal'): 90}, notYet: 10, saved: saved), [
      MapKind('Rock---Heavy Metal'),
    ]);
    expect(_choose({MapKind('Rock---Heavy Metal'): 89}, notYet: 11, saved: saved), saved);
    expect(_choose({MapKind('Rock---Heavy Metal'): 89}, notYet: 11), isEmpty);
    expect(_choose({}, saved: saved), saved);
    expect(_choose({MapKind('Rock'): 0}, saved: saved), saved);
  });

  test('a full town gives the smallest parts back, of equal ones the later', () {
    final songs = {
      ..._eightSmallKinds,
      MapKind('Rock'): 10,
      MapKind('Rock---Heavy Metal'): 25,
      MapKind('Rock---Punk'): 12,
      MapKind('Rock---Indie Rock'): 20,
      MapKind('Rock---Classic Rock'): 12,
    };
    const saved = [
      MapKind('Rock---Classic Rock'),
      MapKind('Rock---Heavy Metal'),
      MapKind('Rock---Indie Rock'),
      MapKind('Rock---Punk'),
    ];
    expect(_choose(songs, saved: saved, limit: 13), hasLength(4));
    expect(_choose(songs, saved: saved, limit: 12), [
      MapKind('Rock---Classic Rock'),
      MapKind('Rock---Heavy Metal'),
      MapKind('Rock---Indie Rock'),
    ]);
    expect(_choose(songs, saved: saved, limit: 10), [MapKind('Rock---Heavy Metal')]);
    expect(_choose(songs, saved: saved, limit: 9), isEmpty);
  });

  test('a saved part keeps its place from a bigger one that waits', () {
    // Punk alone would not be chosen: Heavy metal, Indie rock and Classic rock are bigger.
    expect(_choose(_rockLibrary, saved: [MapKind('Rock---Punk')], limit: 12), [
      MapKind('Rock---Heavy Metal'),
      MapKind('Rock---Indie Rock'),
      MapKind('Rock---Punk'),
    ]);
  });

  group('a swap in a full town', () {
    const small = [MapKind('Latin---Salsa'), MapKind('Latin---Samba'), MapKind('Latin---Tango')];
    Map<MapKind, int> songs({required int hipHop, int house = 0}) => {
      for (final kind in nineGenres) kind: 5,
      MapKind('Latin---Salsa'): 22,
      MapKind('Latin---Tango'): 20,
      MapKind('Latin---Samba'): 21,
      MapKind('Electronic---Hip Hop'): hipHop,
      MapKind('Electronic---House'): house,
    };

    List<MapKind> choose(Map<MapKind, int> songs, List<MapKind> saved) =>
        _choose(songs, saved: saved, limit: 12);

    test('needs three times the songs of the smallest part', () {
      expect(choose(songs(hipHop: 60), small), [
        MapKind('Electronic---Hip Hop'),
        MapKind('Latin---Salsa'),
        MapKind('Latin---Samba'),
      ]);
      expect(choose(songs(hipHop: 59), small), small);
    });

    test('happens for each part that is big enough for it, all at one opening', () {
      final library = songs(hipHop: 400, house: 300);
      final parts = choose(library, small);
      expect(parts, [
        MapKind('Electronic---Hip Hop'),
        MapKind('Electronic---House'),
        MapKind('Latin---Salsa'),
      ]);
      expect(choose(library, parts), parts);
    });

    test('that takes all but one part out of a kind brings that one too', () {
      final library = {
        ...songs(hipHop: 0),
        MapKind('Rock'): 0,
        MapKind('Rock---Punk'): 300,
        MapKind('Rock---Indie Rock'): 60,
      };
      // Rock's place, in which only Indie rock is left, becomes Indie rock's.
      expect(choose(library, small), [
        MapKind('Latin---Salsa'),
        MapKind('Latin---Samba'),
        MapKind('Rock---Indie Rock'),
        MapKind('Rock---Punk'),
      ]);
    });

    test('does not happen when there is no place for any part', () {
      expect(_choose(songs(hipHop: 400), saved: small, limit: 9), isEmpty);
    });
  });

  test('a saved kind, twice the same part and parts without songs do no harm', () {
    const saved = [
      MapKind('Blues---Boogie Woogie'),
      MapKind('Rock'),
      MapKind('Rock---Punk'),
      MapKind('Rock---Punk'),
    ];
    expect(_choose({MapKind('Rock---Punk'): 12, MapKind('Rock'): 5}, saved: saved), [
      MapKind('Rock---Punk'),
    ]);
  });

  test('any library: any order of the input gives the same town, and so does its own choice', () {
    final random = Random(5);
    for (var round = 0; round < 1000; round++) {
      final songs = _randomLibrary(random);
      final all = songs.values.fold(0, (sum, count) => sum + count);
      final saved = [
        for (final part in _manyKinds)
          if (part.isStyle && random.nextInt(4) == 0) part,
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
      for (final part in _manyKinds.where((kind) => kind.isStyle)) {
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
