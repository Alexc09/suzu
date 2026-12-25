import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/queries/library_song.dart';
import 'package:music_player/data/smart_playlist_providers.dart';
import 'package:music_player/features/playlists/smart/rule_draft.dart';
import 'package:music_player/features/playlists/smart/smart_wording.dart';

/// The rule sheet's logic and the rules in plain words (made-up values).
void main() {
  test('a style ticked under either of its groups is one tick', () {
    // Both labels, as an older rule can hold them.
    final draft = SmartRuleDraft.of(
      const SmartRule(
        field: SmartField.style,
        op: SmartOp.isAny,
        values: ['Electronic---Disco', 'Funk / Soul---Disco', 'Electronic---'],
      ),
    );
    expect(draft.isPicked('Funk / Soul---Disco'), isTrue);
    expect(draft.isPicked('Rock---'), isFalse, reason: 'a whole family is no style');
    final unticked = draft.toggled('Electronic---Disco');
    expect(unticked.rule.values, ['Electronic---']);
    expect(unticked.toggled('Funk / Soul---Disco').rule.values, [
      'Electronic---',
      'Funk / Soul---Disco',
    ]);
  });

  final wording = SmartWording(AppLocalizationsEn(), const []);

  group('rules in plain words', () {
    test('every kind of rule reads as the design writes it', () {
      String text(SmartRule rule) => wording.ruleText(rule);
      expect(
        text(const SmartRule(field: SmartField.mood, op: SmartOp.isAny, values: ['relaxed'])),
        'Mood is relaxed',
      );
      expect(
        text(const SmartRule(field: SmartField.language, op: SmartOp.isNot, values: ['ja', 'ko'])),
        'Language is not Japanese or Korean',
      );
      expect(
        text(const SmartRule(field: SmartField.instrument, op: SmartOp.hasNo, values: ['violin'])),
        'Instrument has no violin',
      );
      expect(
        text(const SmartRule(field: SmartField.bpm, op: SmartOp.orMore, number: 120)),
        'BPM 120 or more',
      );
      expect(
        text(const SmartRule(field: SmartField.bpm, op: SmartOp.below, number: 110)),
        'BPM below 110',
      );
      expect(
        text(
          const SmartRule(
            field: SmartField.year,
            op: SmartOp.between,
            number: 2010,
            secondNumber: 2015,
          ),
        ),
        'Year between 2010 and 2015',
      );
      expect(
        text(const SmartRule(field: SmartField.plays, op: SmartOp.moreThan, number: 10)),
        'Played more than 10 times',
      );
      expect(
        text(const SmartRule(field: SmartField.vocals, op: SmartOp.isAny, values: ['no'])),
        'Vocals is no',
      );
      expect(
        text(const SmartRule(field: SmartField.liked, op: SmartOp.isAny, values: ['yes'])),
        'Favourite is yes',
      );
      expect(
        text(
          SmartRule(field: SmartField.rating, op: SmartOp.isAny, values: [SmartRating.rated.name]),
        ),
        'Rating is any',
      );
      expect(
        text(const SmartRule(field: SmartField.folder, op: SmartOp.isIn, values: ['Music/K-Pop/'])),
        'Folder is in Music/K-Pop',
      );
      expect(
        text(const SmartRule(field: SmartField.style, op: SmartOp.isAny, values: ['Pop---K-pop'])),
        'Style is K-pop',
      );
      expect(
        wording.rulesText(const [
          SmartRule(field: SmartField.mood, op: SmartOp.isAny, values: ['relaxed']),
          SmartRule(field: SmartField.language, op: SmartOp.isAny), // unfinished: left out
          SmartRule(field: SmartField.bpm, op: SmartOp.below, number: 110),
        ]),
        'Mood is relaxed · BPM below 110',
      );
    });

    test('the top folder has a name; style groups come from the full label', () {
      expect(wording.folderLabel(''), 'Music (top folder)');
      expect(SmartWording.styleGroup('Electronic---House'), 'Electronic');
      expect(SmartWording.styleGroup('Ambient'), isNull);
    });
  });

  group('the rule being changed', () {
    test('a "between" typed high to low is saved low to high (design review B04)', () {
      final typed = SmartRuleDraft.of(
        SmartRule.start(SmartField.bpm),
      ).withOp(SmartOp.between).withNumber(100).withSecondNumber(90);
      expect(typed.finishedRule.number, 90);
      expect(typed.finishedRule.secondNumber, 100);
      expect(wording.ruleText(typed.finishedRule), 'BPM between 90 and 100');
      final inOrder = typed.withNumber(80);
      expect(inOrder.finishedRule, inOrder.rule);
    });

    test('between starts from the design numbers; ticks toggle; one-value fields replace', () {
      final bpm = SmartRuleDraft.of(SmartRule.start(SmartField.bpm)).withOp(SmartOp.between);
      expect((bpm.rule.number, bpm.rule.secondNumber), (100, 130));
      final year = SmartRuleDraft.of(SmartRule.start(SmartField.year)).withOp(SmartOp.between);
      expect((year.rule.number, year.rule.secondNumber), (2015, 2020));

      var mood = SmartRuleDraft.of(SmartRule.start(SmartField.mood));
      expect(mood.rule.isReady, isFalse);
      mood = mood.toggled('happy').toggled('sad').toggled('happy');
      expect(mood.rule.values, ['sad']);

      final liked = SmartRuleDraft.of(
        SmartRule.start(SmartField.liked),
      ).toggled('yes').toggled('no');
      expect(liked.rule.values, ['no']);
    });

    test('typed numbers', () {
      expect(parseRuleNumber(' 120 '), 120);
      expect(parseRuleNumber(''), isNull);
      expect(parseRuleNumber('abc'), isNull);
    });

    test('the live count uses the other rules too, and waits for a finished rule', () {
      LibrarySong song(int id, String artist, int? year) => LibrarySong(
        id: id,
        mediaStoreId: id,
        title: 'Song $id',
        artist: artist,
        album: '',
        relativePath: 'Music/',
        durationMs: 1000,
        dateAddedSec: 0,
        year: year,
      );
      final library = SmartLibrary(
        songs: [song(1, 'Kim', 2016), song(2, 'Kim', 2001), song(3, 'Sato', 2018)],
        labels: SmartLibrary.empty.labels,
        factsBySongId: const {},
      );
      const kim = SmartRule(field: SmartField.artist, op: SmartOp.isAny, values: ['Kim']);
      final year = SmartRuleDraft.of(SmartRule.start(SmartField.year)); // from 2015
      expect(liveMatchCount(year, const [], library), 2);
      expect(liveMatchCount(year, const [kim], library), 1);
      expect(liveMatchCount(year.withNumber(null), const [kim], library), isNull);
    });
  });

  group('list rows', () {
    final values = [
      for (final (name, count) in [
        ('Kim', 3),
        ('Sato', 9),
        ('Ana Kimura', 1),
        ('Bo', 9),
        ('Joakim', 2),
      ])
        SmartValueCount(name, count),
    ];

    test('most songs, then by name; search ranks word starts first', () {
      final all = smartListRows(values: values, picked: [], query: '', labelOf: (v) => v);
      expect([for (final r in all.rows) r.value], ['Bo', 'Sato', 'Kim', 'Joakim', 'Ana Kimura']);
      expect(all.hiddenCount, 0);

      final found = smartListRows(values: values, picked: [], query: 'KIM', labelOf: (v) => v);
      // "Kim" and "Ana Kimura" start a word with "kim"; "Joakim" only has it inside.
      expect([for (final r in found.rows) r.value], ['Kim', 'Ana Kimura', 'Joakim']);

      final joined = smartListRows(values: values, picked: [], query: 'anakim', labelOf: (v) => v);
      expect([for (final r in joined.rows) r.value], ['Ana Kimura']);

      final none = smartListRows(values: values, picked: [], query: 'xyz', labelOf: (v) => v);
      expect(none.rows, isEmpty);
    });

    test('at most the limit, then how many more', () {
      final many = [for (var i = 0; i < 45; i++) SmartValueCount('Artist $i', 1)];
      final rows = smartListRows(values: many, picked: ['Artist 9'], query: '', labelOf: (v) => v);
      expect(rows.rows, hasLength(smartListMaxShown + 1));
      // "Artist 9" sorts last by name, past the limit: still shown so it can be unpicked.
      expect(rows.rows.last.value, 'Artist 9');
      expect(rows.hiddenCount, 4);
    });

    test('picking a value never moves any row', () {
      List<String> order(List<String> picked) => [
        for (final r in smartListRows(
          values: values,
          picked: picked,
          query: '',
          labelOf: (v) => v,
        ).rows)
          r.value,
      ];
      final before = order([]);
      expect(order(['Kim']), before);
      expect(order(['Kim', 'Ana Kimura']), before);
    });

    test('a picked value the search leaves out stays, at the end', () {
      final found = smartListRows(values: values, picked: ['Bo'], query: 'kim', labelOf: (v) => v);
      expect([for (final r in found.rows) r.value], ['Kim', 'Ana Kimura', 'Joakim', 'Bo']);
    });
  });

  test('a genre in a rule shows its plain name; what is stored stays', () {
    const family = 'Stage & Screen---';
    const rule = SmartRule(field: SmartField.style, op: SmartOp.isAny, values: [family]);
    expect(wording.valueLabel(SmartField.style, family), 'Film, games and stage');
    expect(wording.ruleText(rule), 'Style is Film, games and stage');
    expect(rule.values, [family]);
    const values = [SmartValueCount('Stage & Screen---Score', 5), SmartValueCount(family, 9)];
    for (final typed in ['Stage & Screen', 'film, games']) {
      final found = smartListRows(
        values: values,
        picked: const [],
        query: typed,
        labelOf: (v) => wording.valueLabel(SmartField.style, v),
        otherNamesOf: (v) => wording.otherNames(SmartField.style, v),
      );
      expect(found.rows, hasLength(2), reason: typed);
    }
  });

  test('a library label count is the label, not the short name', () {
    // The style values stay full labels; the sheet shows the short name.
    expect(wording.valueLabel(SmartField.style, 'Pop---K-pop'), 'K-pop');
    expect(shortStyleName('Pop---K-pop'), 'K-pop');
  });

  test('the Tempo hint uses the tempo cut-offs from tuning.json', () {
    expect(
      wording.hint(SmartField.bpm, SmartLibrary.empty),
      'Beats per minute. Slow is under 90, fast is 130 or more.',
    );
    expect(
      wording.hint(
        SmartField.bpm,
        SmartLibrary.empty,
        tempoWords: const SongTagTuning(tempoMediumFromBpm: 85, tempoFastFromBpm: 140),
      ),
      'Beats per minute. Slow is under 85, fast is 140 or more.',
    );
  });
}
