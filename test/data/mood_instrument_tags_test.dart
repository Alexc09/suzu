import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/logic/song_facts.dart';

import 'test_kit.dart';

const _tuning = LabelTuning();

Set<InstrumentTag> instrumentTagsOf(Map<String, double> scores) =>
    aiInstrumentTags(instruments(scores), _tuning);

SongLabelGuesses song(
  int id, {
  double? relaxed,
  double? happy,
  double? party,
  double? acoustic,
  Map<String, double>? instrumentScores,
}) => SongLabelGuesses(
  songId: id,
  styles: const ['Electronic---House'],
  styleScores: const [0.6],
  hasVocals: false,
  languageCode: null,
  languageProbability: null,
  scores: MoodInstrumentScores(
    relaxed: relaxed,
    happy: happy,
    party: party,
    acoustic: acoustic,
    instrumentScoresJson: instrumentScores == null
        ? null
        : encodeInstrumentScores(instruments(instrumentScores)),
  ),
);

TagFamilyFix fix(
  int? songId,
  TagFamily family,
  LabelFixAction action, [
  String? value,
]) =>
    TagFamilyFix(songId: songId, family: family, action: action, value: value);

void main() {
  test('the decided numbers are the defaults', () {
    expect(_tuning.moodMinScore, 0.7);
    expect(_tuning.instrumentTopRank, 3);
    expect(_tuning.instrumentMinScore, 0.3);
  });

  group('Moods', () {
    test('every mood shows from 0.70, not at 0.69', () {
      expect(
        aiMoods(
          const MoodInstrumentScores(
            relaxed: 0.70,
            happy: 0.95,
            sad: 0.69,
            aggressive: 0.1,
            party: 0.70,
            acoustic: 0.69,
          ),
          _tuning,
        ),
        {SongMood.relaxed, SongMood.happy, SongMood.party},
      );
    });

    test('the strongest of the first four always shows, however weak', () {
      const weak = MoodInstrumentScores(
        relaxed: 0.2,
        happy: 0.3,
        sad: 0.3,
        aggressive: 0.1,
        party: 0.6,
      );
      // A tie goes to the earlier one; Party is stronger, but not one of the first four.
      expect(strongestMood(weak), SongMood.happy);
      expect(aiMoods(weak, _tuning), {SongMood.happy});
    });

    const sadAndRelaxed = MoodInstrumentScores(relaxed: 0.95, sad: 0.8, acoustic: 0.9);

    test('a song that is both Sad and Relaxed is only Sad', () {
      expect(aiMoods(sadAndRelaxed, _tuning), {SongMood.sad, SongMood.acoustic});
      // Sad under the limit is not a mood of the song, so Relaxed stays.
      expect(aiMoods(const MoodInstrumentScores(relaxed: 0.95, sad: 0.69), _tuning), {
        SongMood.relaxed,
      });
    });

    Set<SongMood> moodsAfter(List<TagFamilyFix> fixes) =>
        computeFamilyLabels(
          [(songId: 1, scores: sadAndRelaxed)],
          fixes,
          _tuning,
        ).moodsBySongId[1] ??
        const {};

    test('"Not Sad" brings Relaxed back, unless it was taken off too', () {
      final notSad = fix(1, TagFamily.mood, LabelFixAction.remove, 'sad');
      final notRelaxed = fix(1, TagFamily.mood, LabelFixAction.remove, 'relaxed');
      expect(moodsAfter([notSad]), {SongMood.relaxed, SongMood.acoustic});
      expect(moodsAfter([notRelaxed, notSad]), {SongMood.acoustic});
      expect(moodsAfter([notSad, notRelaxed]), {SongMood.acoustic});
    });

    test('moods the user picks stay as picked, also Sad with Relaxed', () {
      final none = fix(1, TagFamily.mood, LabelFixAction.clear);
      final sad = fix(1, TagFamily.mood, LabelFixAction.set, 'sad');
      final relaxed = fix(1, TagFamily.mood, LabelFixAction.set, 'relaxed');
      expect(moodsAfter([none]), isEmpty);
      expect(moodsAfter([none, sad]), {SongMood.sad});
      expect(moodsAfter([none, sad, relaxed]), {SongMood.sad, SongMood.relaxed});
      final view = songFamilyTagView(TagFamily.mood, sadAndRelaxed, [none, sad, relaxed], _tuning);
      expect(view.aiTags, ['sad', 'acoustic']);
      expect(view.tags, ['relaxed', 'sad']);
    });

    test('no scores give no mood', () {
      expect(aiMoods(MoodInstrumentScores.none, _tuning), isEmpty);
    });

    test('shown in order: the first four by score, then Party, then Acoustic', () {
      const scores = MoodInstrumentScores(relaxed: 0.7, happy: 0.9, party: 0.75, acoustic: 0.99);
      expect(
        moodsInOrder({SongMood.acoustic, SongMood.party, SongMood.relaxed, SongMood.happy}, scores),
        [SongMood.happy, SongMood.relaxed, SongMood.party, SongMood.acoustic],
      );
    });
  });

  group('Instruments', () {
    test('shows from 0.30, not at 0.29', () {
      expect(instrumentTagsOf({'piano': 0.30}), {InstrumentTag.piano});
      expect(instrumentTagsOf({'piano': 0.29}), isEmpty);
    });

    test('the 4th-highest label is left out even at 0.9', () {
      expect(
        instrumentTagsOf({
          'bass': 0.99,
          'voice': 0.98,
          'synthesizer': 0.95,
          'violin': 0.9,
        }),
        {InstrumentTag.synth},
      );
    });

    test('labels without a tag still take a top-3 place', () {
      expect(
        instrumentTagsOf({
          'strings': 0.9,
          'orchestra': 0.8,
          'cello': 0.7,
          'drums': 0.6,
        }),
        isEmpty,
      );
    });

    test('every guitar kind is Guitar, shown once', () {
      expect(
        instrumentTagsOf({
          'electricguitar': 0.8,
          'acousticguitar': 0.7,
          'piano': 0.6,
        }),
        {InstrumentTag.guitar, InstrumentTag.piano},
      );
      for (final kind in [
        'guitar',
        'electricguitar',
        'acousticguitar',
        'classicalguitar',
      ]) {
        expect(instrumentTagsOf({kind: 0.5}), {
          InstrumentTag.guitar,
        }, reason: kind);
      }
    });

    test('each label maps to its tag', () {
      expect(
        instrumentTagsOf({'piano': 0.9, 'synthesizer': 0.8, 'drums': 0.7}),
        {InstrumentTag.piano, InstrumentTag.synth, InstrumentTag.drums},
      );
      expect(instrumentTagsOf({'violin': 0.9}), {InstrumentTag.violin});
    });

    test('equal scores rank by label name, so the result never changes', () {
      // drums, piano and synthesizer win the 3 places over violin.
      expect(
        instrumentTagsOf({
          'violin': 0.5,
          'synthesizer': 0.5,
          'piano': 0.5,
          'drums': 0.5,
        }),
        {InstrumentTag.drums, InstrumentTag.piano, InstrumentTag.synth},
      );
    });

    test('a bigger rank lets more labels in', () {
      const wider = LabelTuning(instrumentTopRank: 4);
      expect(
        aiInstrumentTags(
          instruments({
            'bass': 0.99,
            'voice': 0.98,
            'synthesizer': 0.95,
            'violin': 0.9,
          }),
          wider,
        ),
        {InstrumentTag.synth, InstrumentTag.violin},
      );
    });
  });

  group('library labels with fixes', () {
    final songs = [
      song(
        1,
        happy: 0.8,
        relaxed: 0.1,
        party: 0.9,
        instrumentScores: {'violin': 0.9, 'piano': 0.5},
      ),
      song(2, relaxed: 0.4, party: 0.75, acoustic: 0.2, instrumentScores: {'drums': 0.6}),
      song(3), // No scores at all.
    ];
    FamilyLabels families([List<TagFamilyFix> fixes = const []]) =>
        computeLibraryLabels(songs, const [], _tuning, familyFixes: fixes).families;

    test('without fixes', () {
      expect(families().moodsBySongId, {
        1: {SongMood.happy, SongMood.party},
        2: {SongMood.relaxed, SongMood.party},
      });
      expect(families().instrumentsBySongId, {
        1: {InstrumentTag.violin, InstrumentTag.piano},
        2: {InstrumentTag.drums},
      });
      expect(families().moodCounts, const [
        FamilyLabelCount(TagFamily.mood, 'party', 2),
        FamilyLabelCount(TagFamily.mood, 'relaxed', 1),
        FamilyLabelCount(TagFamily.mood, 'happy', 1),
      ]);
      expect(families().instrumentCounts, const [
        FamilyLabelCount(TagFamily.instrument, 'piano', 1),
        FamilyLabelCount(TagFamily.instrument, 'drums', 1),
        FamilyLabelCount(TagFamily.instrument, 'violin', 1),
      ]);
    });

    test('the user\'s fixes win: "Not Happy", "No violin", adding one', () {
      final labels = computeLibraryLabels(
        songs,
        const [],
        _tuning,
        familyFixes: [
          fix(1, TagFamily.mood, LabelFixAction.remove, 'happy'),
          fix(1, TagFamily.instrument, LabelFixAction.remove, 'violin'),
          fix(3, TagFamily.instrument, LabelFixAction.set, 'guitar'),
          fix(3, TagFamily.mood, LabelFixAction.set, 'acoustic'),
        ],
      );
      expect(labels.families.moodsBySongId[1], {SongMood.party});
      expect(labels.families.instrumentsBySongId[1], {InstrumentTag.piano});
      expect(labels.songIdsWithInstrument(InstrumentTag.guitar), [3]);
      expect(labels.songIdsWithMood(SongMood.acoustic), [3]);
      expect(labels.songIdsWithMood(SongMood.party), [1, 2]);
    });

    test('the latest fix wins, and "don\'t tag" clears one family only', () {
      final after = families([
        fix(2, TagFamily.mood, LabelFixAction.remove, 'party'),
        fix(2, TagFamily.mood, LabelFixAction.set, 'party'),
        fix(1, TagFamily.instrument, LabelFixAction.clear),
      ]);
      expect(after.moodsBySongId[2], {SongMood.relaxed, SongMood.party});
      expect(after.instrumentsBySongId.containsKey(1), isFalse);
      expect(after.moodsBySongId[1], {SongMood.happy, SongMood.party});
    });

    test('a "don\'t tag" of a part of the moods leaves the other part to the AI', () {
      expect(
        families([
          fix(1, TagFamily.mood, LabelFixAction.clear, MoodPart.firstFour.name),
          fix(1, TagFamily.mood, LabelFixAction.set, 'sad'),
          fix(2, TagFamily.mood, LabelFixAction.clear, MoodPart.partyAndAcoustic.name),
        ]).moodsBySongId,
        {
          1: {SongMood.sad, SongMood.party},
          2: {SongMood.relaxed},
        },
      );
      expect(
        families([fix(1, TagFamily.mood, LabelFixAction.clear)]).moodsBySongId.containsKey(1),
        isFalse,
      );
    });

    test('"Hide this label" leaves it out of the counts only', () {
      final labels = computeLibraryLabels(
        songs,
        const [],
        _tuning,
        familyFixes: [fix(null, TagFamily.mood, LabelFixAction.hide, 'party')],
      );
      expect(labels.families.moodCounts.map((c) => c.label), ['relaxed', 'happy']);
      expect(labels.families.allMoodCounts.map((c) => c.label), ['party', 'relaxed', 'happy']);
      expect(labels.songIdsWithMood(SongMood.party), [1, 2]);
    });

    test('a fix naming an unknown tag changes nothing', () {
      expect(families([fix(2, TagFamily.mood, LabelFixAction.set, 'loud')]).moodsBySongId[2], {
        SongMood.relaxed,
        SongMood.party,
      });
    });
  });

  test('song facts carry the tags and which families the user fixed', () {
    SongTagGuesses tags(SongLabelGuesses labels) =>
        SongTagGuesses(labels: labels, bpm: 120, danceability: 0.5);
    final facts = computeLibraryFacts(
      [
        tags(song(1, happy: 0.2, party: 0.9, instrumentScores: {'piano': 0.8})),
        tags(song(2)),
      ],
      const [],
      labelTuning: _tuning,
      tagTuning: const SongTagTuning(),
      familyFixes: [fix(1, TagFamily.instrument, LabelFixAction.set, 'violin')],
    ).factsBySongId;
    expect(facts[1]!.moods, {SongMood.happy, SongMood.party});
    expect(facts[1]!.instruments, {InstrumentTag.piano, InstrumentTag.violin});
    expect(facts[1]!.fixedFamilies, {TagFamily.instrument});
    expect(facts[2]!.moods, isEmpty);
    expect(facts[2]!.instruments, isEmpty);
    expect(facts[2]!.fixedFamilies, isEmpty);
  });

  test('stored instrument scores decode back exactly', () {
    final scores = instruments({'piano': 0.971, 'violin': 0.3});
    expect(decodeInstrumentScores(encodeInstrumentScores(scores)), scores);
    expect(decodeInstrumentScores(null), isEmpty);
  });
}
