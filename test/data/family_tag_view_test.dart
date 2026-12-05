import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/data/logic/labels.dart';

import 'test_kit.dart';

/// Song info and the "Wrong tag?" sheets read one song's Sound and
/// Instrument tags from `songFamilyTagView`: the rules at their cut-offs
/// (Sound ≥ 70%; Instruments in the top 3 of 40 and ≥ 30%), then the user's
/// fixes, which always win.
void main() {
  const tuning = LabelTuning();

  SoundInstrumentScores scores({
    double party = 0,
    double acoustic = 0,
    double electronic = 0,
    Map<String, double> instrumentScores = const {},
  }) => SoundInstrumentScores(
    party: party,
    acoustic: acoustic,
    electronic: electronic,
    instrumentScoresJson: encodeInstrumentScores(instruments(instrumentScores)),
  );

  SongFamilyTagView view(
    TagFamily family,
    SoundInstrumentScores scores, [
    List<TagFamilyFix> fixes = const [],
  ]) => songFamilyTagView(family, scores, fixes, tuning);

  test('the tuning cut-offs are the ones the user decided', () {
    expect(tuning.soundMinScore, 0.7);
    expect(tuning.instrumentTopRank, 3);
    expect(tuning.instrumentMinScore, 0.3);
  });

  test('a sound tag shows at 70% and not at 69%', () {
    final sounds = view(
      TagFamily.sound,
      scores(party: 0.70, acoustic: 0.69, electronic: 0.95),
    );
    expect(sounds.aiTags, ['electronic', 'party']);
    expect(sounds.tags, ['electronic', 'party']);
    expect(sounds.scoreByTag['acoustic'], 0.69);
    expect(sounds.allTagsByScore, ['electronic', 'party', 'acoustic']);
    expect(sounds.isFixed, isFalse);
  });

  test('an instrument shows only in the top 3 of 40 and at 30% or more', () {
    final song = scores(
      instrumentScores: {
        'voice': 0.9, // Not a tag, but it takes a top-3 place.
        'piano': 0.8,
        'violin': 0.29, // Third, but under 30%.
        'drums': 0.2,
      },
    );
    expect(view(TagFamily.instrument, song).tags, ['piano']);

    final atCutOff = scores(
      instrumentScores: {'piano': 0.8, 'synthesizer': 0.5, 'violin': 0.30},
    );
    expect(view(TagFamily.instrument, atCutOff).tags, [
      'piano',
      'synth',
      'violin',
    ]);

    final fourth = scores(
      instrumentScores: {
        'piano': 0.8,
        'synthesizer': 0.7,
        'drums': 0.6,
        'guitar': 0.5,
      },
    );
    expect(view(TagFamily.instrument, fourth).tags, [
      'piano',
      'synth',
      'drums',
    ]);
  });

  test('every guitar kind counts as Guitar, scored by the highest one', () {
    final song = view(
      TagFamily.instrument,
      scores(instrumentScores: {'acousticguitar': 0.6, 'electricguitar': 0.4}),
    );
    expect(song.tags, ['guitar']);
    expect(song.scoreByTag['guitar'], 0.6);
  });

  test('the user\'s fix wins over the rules and marks the row fixed', () {
    final song = scores(party: 0.9, electronic: 0.2);
    final added = view(
      TagFamily.sound,
      song,
      familyFixesFor(1, TagFamily.sound, ['party', 'electronic']),
    );
    expect(added.aiTags, ['party']);
    expect(added.tags, ['party', 'electronic']);
    expect(added.isFixed, isTrue);

    final cleared = view(
      TagFamily.sound,
      song,
      familyFixesFor(1, TagFamily.sound, const []),
    );
    expect(cleared.tags, isEmpty);
    expect(cleared.isFixed, isTrue);

    // A fix of the other family changes nothing here.
    final other = view(
      TagFamily.sound,
      song,
      familyFixesFor(1, TagFamily.instrument, const []),
    );
    expect(other.tags, ['party']);
    expect(other.isFixed, isFalse);
  });

  test('"Not Party" from a label page hides the tag but is no sheet fix', () {
    final song = view(TagFamily.sound, scores(party: 0.9), const [
      TagFamilyFix(
        songId: 1,
        family: TagFamily.sound,
        action: LabelFixAction.remove,
        value: 'party',
      ),
    ]);
    expect(song.tags, isEmpty);
    expect(song.isFixed, isFalse);
  });

  test('a song without scores has nothing to show or add', () {
    final song = view(TagFamily.sound, SoundInstrumentScores.none);
    expect(song.hasScores, isFalse);
    expect(song.tags, isEmpty);
  });

  test('a fix stores the whole list: clear first, then each tag', () {
    final fixes = familyFixesFor(7, TagFamily.instrument, ['piano', 'violin']);
    expect(
      [for (final f in fixes) (f.songId, f.action, f.value)],
      [
        (7, LabelFixAction.clear, null),
        (7, LabelFixAction.set, 'piano'),
        (7, LabelFixAction.set, 'violin'),
      ],
    );
  });

  test('labelDisplayName refuses Sound labels: the UI words them', () {
    expect(
      () => labelDisplayName(LabelKind.sound, 'electronic'),
      throwsArgumentError,
    );
    expect(tagFamilyOf(LabelKind.instrument), TagFamily.instrument);
    expect(tagFamilyOf(LabelKind.style), isNull);
  });
}
