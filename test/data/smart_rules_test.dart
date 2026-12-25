import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/logic/smart_rule_matching.dart';
import 'package:music_player/data/logic/smart_rules.dart';
import 'package:music_player/data/logic/song_facts.dart';
import 'package:music_player/data/queries/library_song.dart';

/// Smart playlists' rules: the JSON codec and the matching of the fields (chord
/// progressions: progression_rules_test.dart) (made-up songs).

LibrarySong _song(
  int id,
  String title, {
  String artist = 'Artist A',
  String album = 'Album A',
  String folder = 'Music/Pop/',
  int? year,
  int durationMs = 200000,
}) => LibrarySong(
  id: id,
  mediaStoreId: 100 + id,
  title: title,
  artist: artist,
  album: album,
  relativePath: folder,
  durationMs: durationMs,
  dateAddedSec: 1700000000,
  year: year,
);

SongFacts _facts(
  int id, {
  Set<String> styles = const {},
  bool hasVocals = true,
  String? language,
  Set<SongMood> moods = const {},
  int? bpm,
  SongEnergy energyWord = SongEnergy.steady,
  Set<InstrumentTag> instruments = const {},
  String? key,
}) => SongFacts(
  songId: id,
  styles: styles,
  hasVocals: hasVocals,
  languageCode: language,
  moods: moods,
  bpm: bpm,
  tempo: null,
  energy: 0,
  energyWord: energyWord,
  aiTopStyle: null,
  aiLanguageCode: language,
  aiLanguageProbability: null,
  fixedFields: const {},
  instruments: instruments,
  musicalKey: key,
);

/// Songs 1–3 are analysed, song 4 is not.
SmartLibrary _library() => SmartLibrary(
  songs: [
    _song(1, 'Bravo', artist: 'Kim', album: 'Seoul', folder: 'Music/K-Pop/', year: 2015),
    _song(2, 'alpha', artist: 'Sato', album: 'Tokyo', folder: 'Music/K-Pop/Live/', year: 2010),
    _song(3, 'Track 10', folder: 'Music/K-Pop Extra/', year: 0),
    _song(4, 'Track 2', artist: 'Kim', folder: 'Music/Classical/'),
  ],
  labels: const LibraryLabels(
    stylesBySongId: {},
    languageBySongId: {},
    styleCounts: [LabelCount(LabelKind.style, 'Pop---K-pop', 2)],
    languageCounts: [
      LabelCount(LabelKind.language, 'ja', 1),
      LabelCount(LabelKind.language, 'ko', 1),
    ],
    // Punk is hidden by the user.
    allStyleCounts: [
      LabelCount(LabelKind.style, 'Pop---K-pop', 2),
      LabelCount(LabelKind.style, 'Rock---Punk', 1),
    ],
    allLanguageCounts: [
      LabelCount(LabelKind.language, 'ja', 1),
      LabelCount(LabelKind.language, 'ko', 1),
    ],
  ),
  factsBySongId: {
    1: _facts(
      1,
      styles: {'Pop---K-pop'},
      language: 'ko',
      moods: {SongMood.happy, SongMood.party},
      bpm: 128,
      energyWord: SongEnergy.energetic,
      instruments: {InstrumentTag.synth},
      key: 'C major',
    ),
    2: _facts(
      2,
      styles: {'Electronic---K-pop'},
      language: 'ja',
      moods: {SongMood.relaxed, SongMood.party},
      bpm: 100,
      instruments: {InstrumentTag.piano},
      key: 'A minor',
    ),
    3: _facts(3, styles: {'Classical---Baroque'}, hasVocals: false),
  },
  favouriteSongIds: {2},
  starsBySongId: {1: 5, 2: 3},
  playCountsBySongId: {1: 12, 2: 3},
);

List<int> _match(List<SmartRule> rules) => songIdsMatchingSmartRules(rules, _library());

SmartRule _list(SmartField field, List<String> values, {SmartOp? op}) =>
    SmartRule(field: field, op: op ?? field.ops.first, values: values);

SmartRule _num(SmartField field, SmartOp op, int n, [int? m]) =>
    SmartRule(field: field, op: op, number: n, secondNumber: m);

void main() {
  group('order', () {
    test('songs come back by title, as the Songs tab sorts (case and numbers)', () {
      expect(_match(const []), [2, 1, 4, 3]); // alpha, Bravo, Track 2, Track 10
    });
  });

  group('AI fields (after fixes) only match analysed songs', () {
    test('Style matches any style with the same short name', () {
      expect(
        _match([
          _list(SmartField.style, ['Pop---K-pop']),
        ]),
        [2, 1],
      );
      expect(
        _match([
          _list(SmartField.style, ['Pop---K-pop'], op: SmartOp.isNot),
        ]),
        [3],
      );
    });

    test('Mood: "is not" keeps analysed songs without that mood; no mood never matches "is"', () {
      expect(
        _match([
          _list(SmartField.mood, ['relaxed', 'happy']),
        ]),
        [2, 1],
      );
      expect(
        _match([
          _list(SmartField.mood, ['relaxed'], op: SmartOp.isNot),
        ]),
        [1, 3],
      );
    });

    test('Energy', () {
      expect(
        _match([
          _list(SmartField.energy, ['energetic']),
        ]),
        [1],
      );
      expect(
        _match([
          _list(SmartField.energy, ['energetic'], op: SmartOp.isNot),
        ]),
        [2, 3],
      );
    });

    test('Mood: any of the picked ones, or all of them', () {
      SmartRule moods(List<String> values, {bool needsAll = false, SmartOp op = SmartOp.isAny}) =>
          SmartRule(field: SmartField.mood, op: op, values: values, needsAll: needsAll);
      expect(
        _match([
          moods(['happy', 'party']),
        ]),
        [2, 1],
      );
      expect(
        _match([
          moods(['happy', 'party'], needsAll: true),
        ]),
        [1],
      );
      expect(
        _match([
          moods(['happy', 'sad'], needsAll: true),
        ]),
        isEmpty,
      );
      // With one mood, and for "is not", "all" says nothing.
      expect(
        _match([
          moods(['party'], needsAll: true),
        ]),
        [2, 1],
      );
      expect(
        _match([
          moods(['happy', 'sad'], needsAll: true, op: SmartOp.isNot),
        ]),
        [2, 3],
      );
    });

    test('Sad and Relaxed, all of these: the Sad songs, for no song shows both', () {
      final library = _library();
      final withSad = SmartLibrary(
        songs: library.songs,
        labels: library.labels,
        factsBySongId: {
          1: _facts(1, moods: {SongMood.relaxed}),
          2: _facts(2, moods: {SongMood.sad}),
          3: _facts(3, moods: {SongMood.sad, SongMood.party}),
        },
        favouriteSongIds: const {},
        starsBySongId: const {},
        playCountsBySongId: const {},
      );
      List<int> all(List<String> moods) => songIdsMatchingSmartRules([
        SmartRule(field: SmartField.mood, op: SmartOp.isAny, values: moods, needsAll: true),
      ], withSad);
      expect(all(['relaxed', 'sad']), [2, 3]);
      expect(all(['relaxed', 'sad', 'party']), [3]);
      expect(all(['relaxed', 'party']), isEmpty);
    });

    test('Style can name a whole family', () {
      final electronic = [styleFamilyValue('Electronic')];
      expect(_match([_list(SmartField.style, electronic)]), [2]);
      expect(_match([_list(SmartField.style, electronic, op: SmartOp.isNot)]), [1, 3]);
    });

    test('Instrument has / has no', () {
      expect(
        _match([
          _list(SmartField.instrument, ['piano', 'synth']),
        ]),
        [2, 1],
      );
      expect(
        _match([
          _list(SmartField.instrument, ['piano'], op: SmartOp.hasNo),
        ]),
        [1, 3],
      );
    });

    test('Tempo: below, or more, between (both ends, either order); no BPM never matches', () {
      expect(_match([_num(SmartField.bpm, SmartOp.below, 128)]), [2]);
      expect(_match([_num(SmartField.bpm, SmartOp.orMore, 128)]), [1]);
      expect(_match([_num(SmartField.bpm, SmartOp.between, 128, 100)]), [2, 1]);
      expect(_match([_num(SmartField.bpm, SmartOp.between, 101, 127)]), isEmpty);
    });

    test('Key is / is not', () {
      expect(
        _match([
          _list(SmartField.key, ['C major']),
        ]),
        [1],
      );
      expect(
        _match([
          _list(SmartField.key, ['C major'], op: SmartOp.isNot),
        ]),
        [2, 3],
      );
    });

    test('Vocals yes / no', () {
      expect(
        _match([
          _list(SmartField.vocals, [SmartYesNo.yes]),
        ]),
        [2, 1],
      );
      expect(
        _match([
          _list(SmartField.vocals, [SmartYesNo.no]),
        ]),
        [3],
      );
    });

    test('Language is / is not (no language shown counts as "not")', () {
      expect(
        _match([
          _list(SmartField.language, ['ja', 'ko']),
        ]),
        [2, 1],
      );
      expect(
        _match([
          _list(SmartField.language, ['ja'], op: SmartOp.isNot),
        ]),
        [1, 3],
      );
    });

    test('an AI rule leaves out songs that are not analysed, also with other rules', () {
      final rules = [
        _list(SmartField.artist, ['Kim']),
        _list(SmartField.mood, ['sad'], op: SmartOp.isNot),
      ];
      expect(_match(rules), [1]); // song 4 is Kim's too, but not analysed
      expect(
        _match([
          _list(SmartField.artist, ['Kim']),
        ]),
        [1, 4],
      );
    });
  });

  group('file and listening fields', () {
    test('Artist and Album, exact names', () {
      expect(
        _match([
          _list(SmartField.artist, ['Kim', 'Sato']),
        ]),
        [2, 1, 4],
      );
      expect(
        _match([
          _list(SmartField.artist, ['Kim'], op: SmartOp.isNot),
        ]),
        [2, 3],
      );
      expect(
        _match([
          _list(SmartField.album, ['Tokyo']),
        ]),
        [2],
      );
      expect(
        _match([
          _list(SmartField.album, ['Tokyo'], op: SmartOp.isNot),
        ]),
        [1, 4, 3],
      );
    });

    test('Folder counts sub-folders, but not a folder that only starts with the same name', () {
      expect(
        _match([
          _list(SmartField.folder, ['Music/K-Pop/']),
        ]),
        [2, 1],
      );
      expect(
        _match([
          _list(SmartField.folder, ['Music/K-Pop']),
        ]),
        [2, 1],
      );
      expect(
        _match([
          _list(SmartField.folder, ['Music/K-Pop/'], op: SmartOp.isNotIn),
        ]),
        [4, 3],
      );
    });

    test('Year before / from / between; no year (or 0) never matches', () {
      expect(_match([_num(SmartField.year, SmartOp.before, 2015)]), [2]);
      expect(_match([_num(SmartField.year, SmartOp.from, 2015)]), [1]);
      expect(_match([_num(SmartField.year, SmartOp.between, 2015, 2010)]), [2, 1]);
    });

    test('Length longer than / shorter than / between, in the seconds the app shows', () {
      final library = SmartLibrary(
        songs: [
          _song(1, 'a', durationMs: 179999), // shows 2:59
          _song(2, 'b', durationMs: 180900), // shows 3:00
          _song(3, 'c', durationMs: 300999), // shows 5:00
          _song(4, 'd', durationMs: 301000), // shows 5:01
          _song(5, 'unknown', durationMs: 0),
          _song(6, 'z under a second', durationMs: 400),
        ],
        labels: SmartLibrary.empty.labels,
        factsBySongId: const {},
      );
      List<int> match(SmartOp op, int n, [int? m]) =>
          songIdsMatchingSmartRule(_num(SmartField.length, op, n, m), library);
      expect(match(SmartOp.longerThan, 180), [3, 4]);
      expect(match(SmartOp.shorterThan, 300), [1, 2, 6]);
      expect(match(SmartOp.between, 180, 300), [2, 3]);
      expect(match(SmartOp.between, 300, 180), [2, 3]);
    });

    test('Play count: never played is 0; more than and fewer than leave out the number', () {
      expect(_match([_num(SmartField.plays, SmartOp.moreThan, 3)]), [1]);
      expect(_match([_num(SmartField.plays, SmartOp.fewerThan, 3)]), [4, 3]);
      expect(_match([_num(SmartField.plays, SmartOp.fewerThan, 13)]), [2, 1, 4, 3]);
    });

    test('Favourite yes / no', () {
      expect(
        _match([
          _list(SmartField.liked, [SmartYesNo.yes]),
        ]),
        [2],
      );
      expect(
        _match([
          _list(SmartField.liked, [SmartYesNo.no]),
        ]),
        [1, 4, 3],
      );
    });

    test('Rating', () {
      List<int> rating(SmartRating r) => _match([
        _list(SmartField.rating, [r.name]),
      ]);
      expect(rating(SmartRating.fiveStars), [1]);
      expect(rating(SmartRating.fourOrMore), [1]);
      expect(rating(SmartRating.threeOrMore), [2, 1]);
      expect(rating(SmartRating.twoOrMore), [2, 1]);
      expect(rating(SmartRating.rated), [2, 1]);
      expect(rating(SmartRating.notRated), [4, 3]);
    });
  });

  group('several rules', () {
    test('every rule must match; unfinished rules are ignored', () {
      expect(
        _match([
          _list(SmartField.vocals, [SmartYesNo.yes]),
          _num(SmartField.bpm, SmartOp.orMore, 100),
          _list(SmartField.language, const []), // unfinished
        ]),
        [2, 1],
      );
    });

    test('one rule through the public per-rule helpers', () {
      final library = _library();
      final rule = _list(SmartField.key, ['A minor']);
      expect(songIdsMatchingSmartRule(rule, library), [2]);
      expect(smartRuleMatches(rule, library.songs.first, library), isTrue);
    });

    test('"so far" only while analysis runs and a finished rule uses AI tags', () {
      final ai = [
        _list(SmartField.mood, ['sad']),
      ];
      final plain = [
        _list(SmartField.artist, ['Kim']),
      ];
      SmartSoFar? soFar(List<SmartRule> rules, {bool isRunning = true}) => smartSoFarOf(
        rules,
        isAnalysisRunning: isRunning,
        isWaitingForProgressions: false,
        hasProgressionsFailed: false,
      );
      expect(soFar(ai), SmartSoFar.analysis);
      expect(soFar(ai, isRunning: false), isNull);
      expect(soFar(plain), isNull);
      expect(soFar([_list(SmartField.mood, const [])]), isNull);
    });
  });

  group('value lists', () {
    test('list fields: most songs first, then by name; empty values left out', () {
      final library = _library();
      expect(smartValueCounts(SmartField.artist, library), const [
        SmartValueCount('Kim', 2),
        SmartValueCount('Artist A', 1),
        SmartValueCount('Sato', 1),
      ]);
      expect(smartValueCounts(SmartField.language, library), const [
        SmartValueCount('ja', 1),
        SmartValueCount('ko', 1),
      ]);
      expect(smartValueCounts(SmartField.style, library), const [
        SmartValueCount('Pop---K-pop', 2),
      ]);
      expect(smartValueCounts(SmartField.year, library), isEmpty);
    });

    test('a hidden style is listed only while the rule has it, so it can be unticked', () {
      expect(smartValueCounts(SmartField.style, _library(), picked: ['Rock---Punk']), const [
        SmartValueCount('Pop---K-pop', 2),
        SmartValueCount('Rock---Punk', 1),
      ]);
    });

    test('a picked value that no song has any more is listed with 0 songs', () {
      for (final (field, gone) in const [
        (SmartField.style, 'Reggae---Ska'),
        (SmartField.key, 'F# minor'),
        (SmartField.language, 'fr'),
        (SmartField.artist, 'Renamed'),
        (SmartField.album, 'Renamed'),
        (SmartField.folder, 'Music/Gone/'),
        (SmartField.progression, 'axis'),
      ]) {
        final values = smartValueCounts(field, _library(), picked: [gone]);
        expect(values.last, SmartValueCount(gone, 0), reason: field.name);
        expect(
          values.length,
          smartValueCounts(field, _library()).length + 1,
          reason: '${field.name}: the others stay',
        );
      }
    });

    test('a picked value is listed once, as the rule has it, with the songs it matches', () {
      expect(smartValueCounts(SmartField.style, _library(), picked: ['Electronic---K-pop']), const [
        SmartValueCount('Electronic---K-pop', 2),
      ]);
      expect(
        smartValueCounts(
          SmartField.style,
          _library(),
          picked: ['Rock---Ska', 'Reggae---Ska', 'Electronic---K-pop', 'Pop---K-pop'],
        ),
        const [SmartValueCount('Electronic---K-pop', 2), SmartValueCount('Rock---Ska', 0)],
      );
      expect(
        smartValueCounts(SmartField.artist, _library(), picked: [' Kim']).first,
        const SmartValueCount(' Kim', 2),
      );
    });

    test('songs with no artist are one "Unknown artist" value, and the rule finds them (B05)', () {
      final library = SmartLibrary(
        songs: [
          _song(1, 'Blank', artist: ''),
          _song(2, 'Tagged', artist: 'Unknown Artist'),
          _song(3, 'Android', artist: '<unknown>'),
          _song(4, 'Named', artist: 'Kim'),
        ],
        labels: const LibraryLabels(
          stylesBySongId: {},
          languageBySongId: {},
          styleCounts: [],
          languageCounts: [],
        ),
        factsBySongId: const {},
      );
      expect(smartValueCounts(SmartField.artist, library), const [
        SmartValueCount(smartUnknownArtist, 3),
        SmartValueCount('Kim', 1),
      ]);
      expect(
        songIdsMatchingSmartRule(_list(SmartField.artist, [smartUnknownArtist]), library),
        unorderedEquals([1, 2, 3]),
      );
      // A rule saved before with the tag itself still matches every song with no artist.
      expect(
        songIdsMatchingSmartRule(_list(SmartField.artist, ['Unknown Artist']), library),
        unorderedEquals([1, 2, 3]),
      );
    });

    test('choice fields keep their order, with 0 for unused values', () {
      expect(smartValueCounts(SmartField.vocals, _library()), const [
        SmartValueCount('yes', 2),
        SmartValueCount('no', 1),
      ]);
      expect(
        smartValueCounts(SmartField.rating, _library()).last,
        const SmartValueCount('notRated', 2),
      );
    });

    test('year coverage and play history for the hints', () {
      expect(_library().songsWithYearCount, 2);
      expect(_library().hasPlays, isTrue);
      expect(SmartLibrary.empty.hasPlays, isFalse);
    });
  });

  group('JSON', () {
    test('every field round-trips through the stored text', () {
      final rules = [
        for (final field in SmartField.values)
          switch (field.kind) {
            SmartValueKind.number => _num(
              field,
              field.ops.last,
              5,
              field.ops.last == SmartOp.between ? 9 : null,
            ),
            _ => _list(field, [field.choices?.first ?? 'x'], op: field.ops.last),
          },
      ];
      expect(rules.every((r) => r.isReady), isTrue);
      expect(smartRulesFromJsonText(smartRulesToJsonText(rules)), rules);
    });

    test('the stored shape', () {
      expect(
        smartRulesToJson([
          _list(SmartField.language, ['ja', 'ko']),
          _num(SmartField.bpm, SmartOp.between, 100, 130),
          _num(SmartField.bpm, SmartOp.below, 90),
          _num(SmartField.length, SmartOp.longerThan, 180),
          _num(SmartField.length, SmartOp.shorterThan, 300),
        ]),
        [
          {
            'field': 'language',
            'op': 'is',
            'values': ['ja', 'ko'],
          },
          {'field': 'bpm', 'op': 'between', 'from': 100, 'to': 130},
          {'field': 'bpm', 'op': 'below', 'number': 90},
          {'field': 'length', 'op': 'longerThan', 'number': 180},
          {'field': 'length', 'op': 'shorterThan', 'number': 300},
        ],
      );
    });

    test('unknown fields, operators and values from a newer app are dropped', () {
      final rules = smartRulesFromJson([
        {
          'field': 'tempoFeel',
          'op': 'is',
          'values': ['x'],
        },
        {
          'field': 'mood',
          'op': 'isRoughly',
          'values': ['sad'],
        },
        {
          'field': 'mood',
          'op': 'is',
          'values': ['sad', 'dreamy'],
        },
        {
          'field': 'mood',
          'op': 'is',
          'values': ['dreamy'],
        }, // nothing known left
        {'field': 'bpm', 'op': 'between', 'from': 100}, // no second number
        {'field': 'bpm', 'op': 'below', 'number': double.infinity}, // 1e999 in a file
        {
          'field': 'instrument',
          'op': 'is',
          'values': ['piano'],
        }, // wrong op for the field
        'not a rule',
      ]);
      expect(rules, [
        _list(SmartField.mood, ['sad']),
      ]);
    });

    test('a made-up list of endless rules is cut off', () {
      final endless = List.filled(100000, {'field': 'bpm', 'op': 'below', 'number': 90});
      expect(smartRulesFromJson(endless), hasLength(maxSmartRules));
      final artists = List.generate(50000, (i) => 'Artist $i');
      final rule = smartRuleFromJson({'field': 'artist', 'op': 'is', 'values': artists});
      expect(rule!.values, hasLength(maxSmartRuleValues));
    });

    test('"All of these" is stored only where it says something', () {
      const all = SmartRule(
        field: SmartField.mood,
        op: SmartOp.isAny,
        values: ['happy', 'party'],
        needsAll: true,
      );
      expect(smartRulesToJson([all]).single, {
        'field': 'mood',
        'op': 'is',
        'values': ['happy', 'party'],
        'all': true,
      });
      expect(smartRulesFromJsonText(smartRulesToJsonText([all])), [all]);
      expect(
        smartRulesToJson([
          all.copyWith(values: ['happy']),
        ]).single,
        isNot(contains('all')),
      );
      // Rules saved before the choice existed mean any.
      expect(
        smartRulesFromJson([
          {
            'field': 'mood',
            'op': 'is',
            'values': ['happy', 'party'],
          },
        ]).single.needsAll,
        isFalse,
      );
    });

    test('a bare list and broken text are read too', () {
      expect(smartRulesFromJsonText('[{"field":"artist","op":"isNot","values":["Kim"]}]'), [
        _list(SmartField.artist, ['Kim'], op: SmartOp.isNot),
      ]);
      expect(smartRulesFromJsonText('{oops'), isEmpty);
    });
  });

  group('old Sound rules', () {
    Map<String, Object> old(String field, List<String> values, [String op = 'is']) => {
      'field': field,
      'op': op,
      'values': values,
    };
    SmartRule mood(List<String> values, {bool all = false, SmartOp op = SmartOp.isAny}) =>
        SmartRule(field: SmartField.mood, op: op, values: values, needsAll: all);
    SmartRule style(List<String> values, {SmartOp op = SmartOp.isAny}) =>
        SmartRule(field: SmartField.style, op: op, values: values);
    const electronicFamily = 'Electronic---';

    final cases = <String, (List<Map<String, Object>>, List<SmartRule>)>{
      'party or acoustic are moods': (
        [
          old('sound', ['party', 'acoustic']),
        ],
        [
          mood(['party', 'acoustic']),
        ],
      ),
      'electronic is the Electronic styles': (
        [
          old('sound', ['electronic']),
        ],
        [
          style([electronicFamily]),
        ],
      ),
      'party or electronic keeps party only: never more songs than before': (
        [
          old('sound', ['party', 'electronic']),
        ],
        [
          mood(['party']),
        ],
      ),
      'not party and not electronic keeps both': (
        [
          old('sound', ['party', 'electronic'], 'isNot'),
        ],
        [
          mood(['party'], op: SmartOp.isNot),
          style([electronicFamily], op: SmartOp.isNot),
        ],
      ),
      'one sound and one mood become "all of these"': (
        [
          old('sound', ['party']),
          old('mood', ['happy']),
        ],
        [
          mood(['happy', 'party'], all: true),
        ],
      ),
      'several moods and a sound stay two rules, because both must match': (
        [
          old('mood', ['happy', 'sad']),
          old('sound', ['party']),
        ],
        [
          mood(['happy', 'sad']),
          mood(['party']),
        ],
      ),
      'two "is not" rules become one': (
        [
          old('mood', ['sad'], 'isNot'),
          old('sound', ['party'], 'isNot'),
        ],
        [
          mood(['sad', 'party'], op: SmartOp.isNot),
        ],
      ),
      '"is" and "is not" stay two rules': (
        [
          old('mood', ['sad'], 'isNot'),
          old('sound', ['party']),
        ],
        [
          mood(['sad'], op: SmartOp.isNot),
          mood(['party']),
        ],
      ),
      'electronic next to a style rule stays a second rule, so it never adds songs': (
        [
          old('style', ['Pop---K-pop']),
          old('sound', ['electronic']),
        ],
        [
          style(['Pop---K-pop']),
          style([electronicFamily]),
        ],
      ),
      'a broken one is dropped, the others stay': (
        [
          old('sound', ['loud']),
          old('mood', ['sad']),
        ],
        [
          mood(['sad']),
        ],
      ),
    };
    for (final MapEntry(key: name, value: (before, after)) in cases.entries) {
      test(name, () {
        final read = smartRulesFromJson(before);
        expect(read, after);
        expect(smartRulesFromJson(smartRulesToJson(read)), after, reason: 'saved again');
      });
    }
  });

  test('new rules start as the design says', () {
    expect(SmartRule.start(SmartField.bpm), _num(SmartField.bpm, SmartOp.below, 100));
    expect(SmartRule.start(SmartField.plays), _num(SmartField.plays, SmartOp.moreThan, 10));
    expect(SmartRule.start(SmartField.year), _num(SmartField.year, SmartOp.from, 2015));
    expect(SmartRule.start(SmartField.rating).values, ['fourOrMore']);
    expect(SmartRule.start(SmartField.folder).op, SmartOp.isIn);
    expect(SmartRule.start(SmartField.style).isReady, isFalse);
    expect(SmartRule.start(SmartField.length).isReady, isFalse);
  });

  test('a key fix changes the key; "don\'t tag" takes it away', () {
    SongTagGuesses guesses(int id) => SongTagGuesses(
      labels: SongLabelGuesses(
        songId: id,
        styles: const [],
        styleScores: const [],
        hasVocals: true,
        languageCode: null,
        languageProbability: null,
      ),
      bpm: 100,
      danceability: 0.5,
      musicalKey: 'C major',
    );
    final facts = computeLibraryFacts(
      [guesses(1), guesses(2), guesses(3)],
      const [
        UserLabelFix(
          songId: 1,
          field: LabelField.key,
          action: LabelFixAction.set,
          value: 'G minor',
        ),
        UserLabelFix(songId: 2, field: LabelField.key, action: LabelFixAction.clear, value: null),
      ],
      labelTuning: const LabelTuning(),
      tagTuning: const SongTagTuning(),
    ).factsBySongId;
    expect(facts[1]!.musicalKey, 'G minor');
    expect(facts[2]!.musicalKey, isNull);
    expect(facts[3]!.musicalKey, 'C major');
  });

  test('an empty library matches nothing', () {
    expect(songIdsMatchingSmartRules(const [], SmartLibrary.empty), isEmpty);
  });
}
