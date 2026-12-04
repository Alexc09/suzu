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
  double? party,
  double? acoustic,
  double? electronic,
  Map<String, double>? instrumentScores,
}) => SongLabelGuesses(
  songId: id,
  styles: const ['Electronic---House'],
  styleScores: const [0.6],
  hasVocals: false,
  languageCode: null,
  languageProbability: null,
  soundInstrument: SoundInstrumentScores(
    party: party,
    acoustic: acoustic,
    electronic: electronic,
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
    expect(_tuning.soundMinScore, 0.7);
    expect(_tuning.instrumentTopRank, 3);
    expect(_tuning.instrumentMinScore, 0.3);
  });

  group('Sound', () {
    test('each tag shows from 0.70, not at 0.69', () {
      expect(
        aiSoundTags(
          const SoundInstrumentScores(
            party: 0.69,
            acoustic: 0.70,
            electronic: 0.70,
          ),
          _tuning,
        ),
        {SoundTag.acoustic, SoundTag.electronic},
      );
      expect(
        aiSoundTags(
          const SoundInstrumentScores(
            party: 0.70,
            acoustic: 0.69,
            electronic: 0.69,
          ),
          _tuning,
        ),
        {SoundTag.party},
      );
    });

    test('no tag above the cut-off, or no scores, gives no tag', () {
      expect(
        aiSoundTags(
          const SoundInstrumentScores(
            party: 0.1,
            acoustic: 0.2,
            electronic: 0.3,
          ),
          _tuning,
        ),
        isEmpty,
      );
      expect(aiSoundTags(SoundInstrumentScores.none, _tuning), isEmpty);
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
        party: 0.9,
        electronic: 0.8,
        instrumentScores: {'violin': 0.9, 'piano': 0.5},
      ),
      song(2, party: 0.75, acoustic: 0.2, instrumentScores: {'drums': 0.6}),
      song(3), // An older tags file: no Sound or Instrument scores.
    ];

    test('without fixes', () {
      final families = computeLibraryLabels(songs, const [], _tuning).families;
      expect(families.soundsBySongId, {
        1: {SoundTag.party, SoundTag.electronic},
        2: {SoundTag.party},
      });
      expect(families.instrumentsBySongId, {
        1: {InstrumentTag.violin, InstrumentTag.piano},
        2: {InstrumentTag.drums},
      });
      expect(families.soundCounts, const [
        FamilyLabelCount(TagFamily.sound, 'party', 2),
        FamilyLabelCount(TagFamily.sound, 'electronic', 1),
      ]);
      expect(families.instrumentCounts, const [
        FamilyLabelCount(TagFamily.instrument, 'piano', 1),
        FamilyLabelCount(TagFamily.instrument, 'drums', 1),
        FamilyLabelCount(TagFamily.instrument, 'violin', 1),
      ]);
    });

    test('the Electronic sound tag says it is a Sound, not the style', () {
      final labels = computeLibraryLabels(songs, const [], _tuning);
      final electronic = labels.families.soundCounts.singleWhere(
        (c) => c.soundTag == SoundTag.electronic,
      );
      expect(electronic.family, TagFamily.sound);
      expect(electronic.instrumentTag, isNull);
      expect(labels.styleCounts.single.kind, LabelKind.style);
    });

    test('the user\'s fixes win: "Not Party", "No violin", adding one', () {
      final labels = computeLibraryLabels(
        songs,
        const [],
        _tuning,
        familyFixes: [
          fix(1, TagFamily.sound, LabelFixAction.remove, 'party'),
          fix(1, TagFamily.instrument, LabelFixAction.remove, 'violin'),
          fix(3, TagFamily.instrument, LabelFixAction.set, 'guitar'),
          fix(3, TagFamily.sound, LabelFixAction.set, 'acoustic'),
        ],
      );
      expect(labels.families.soundsBySongId[1], {SoundTag.electronic});
      expect(labels.families.instrumentsBySongId[1], {InstrumentTag.piano});
      expect(labels.songIdsWithInstrument(InstrumentTag.guitar), [3]);
      expect(labels.songIdsWithSound(SoundTag.acoustic), [3]);
      expect(labels.songIdsWithSound(SoundTag.party), [2]);
    });

    test('the latest fix wins, and "don\'t tag" clears one family only', () {
      final labels = computeLibraryLabels(
        songs,
        const [],
        _tuning,
        familyFixes: [
          fix(2, TagFamily.sound, LabelFixAction.remove, 'party'),
          fix(2, TagFamily.sound, LabelFixAction.set, 'party'),
          fix(1, TagFamily.instrument, LabelFixAction.clear),
        ],
      );
      expect(labels.families.soundsBySongId[2], {SoundTag.party});
      expect(labels.families.instrumentsBySongId.containsKey(1), isFalse);
      expect(labels.families.soundsBySongId[1], {
        SoundTag.party,
        SoundTag.electronic,
      });
    });

    test('"Hide this label" leaves it out of the counts only', () {
      final labels = computeLibraryLabels(
        songs,
        const [],
        _tuning,
        familyFixes: [fix(null, TagFamily.sound, LabelFixAction.hide, 'party')],
      );
      expect(labels.families.soundCounts.map((c) => c.label), ['electronic']);
      expect(labels.families.allSoundCounts.map((c) => c.label), [
        'party',
        'electronic',
      ]);
      expect(labels.songIdsWithSound(SoundTag.party), [1, 2]);
    });

    test('a fix naming an unknown tag changes nothing', () {
      final labels = computeLibraryLabels(
        songs,
        const [],
        _tuning,
        familyFixes: [fix(2, TagFamily.sound, LabelFixAction.set, 'loud')],
      );
      expect(labels.families.soundsBySongId[2], {SoundTag.party});
    });
  });

  test('song facts carry the tags and which families the user fixed', () {
    SongTagGuesses tags(SongLabelGuesses labels) => SongTagGuesses(
      labels: labels,
      bpm: 120,
      danceability: 0.5,
      moodHappy: 0.5,
      moodSad: 0.1,
      moodRelaxed: 0.2,
      moodAggressive: 0.1,
    );
    final facts = computeLibraryFacts(
      [
        tags(song(1, party: 0.9, instrumentScores: {'piano': 0.8})),
        tags(song(2)),
      ],
      const [],
      labelTuning: _tuning,
      tagTuning: const SongTagTuning(),
      familyFixes: [fix(1, TagFamily.instrument, LabelFixAction.set, 'violin')],
    ).factsBySongId;
    expect(facts[1]!.sounds, {SoundTag.party});
    expect(facts[1]!.instruments, {InstrumentTag.piano, InstrumentTag.violin});
    expect(facts[1]!.fixedFamilies, {TagFamily.instrument});
    expect(facts[2]!.sounds, isEmpty);
    expect(facts[2]!.instruments, isEmpty);
    expect(facts[2]!.fixedFamilies, isEmpty);
  });

  test('stored instrument scores decode back exactly', () {
    final scores = instruments({'piano': 0.971, 'violin': 0.3});
    expect(decodeInstrumentScores(encodeInstrumentScores(scores)), scores);
    expect(decodeInstrumentScores(null), isEmpty);
  });
}
