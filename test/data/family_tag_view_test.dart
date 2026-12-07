import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/data/logic/labels.dart';

import 'test_kit.dart';

/// Song info and the "Wrong tag?" sheets read one song's moods and
/// Instrument tags from `songFamilyTagView`: the rules at their cut-offs
/// (a mood ≥ 70%, and the strongest of the first four; Instruments in the top 3 of 40 and ≥ 30%), then the user's
/// fixes, which always win.
void main() {
  const tuning = LabelTuning();

  MoodInstrumentScores scores({
    double party = 0,
    double acoustic = 0,
    double happy = 0.5,
    double relaxed = 0.1,
    Map<String, double> instrumentScores = const {},
  }) => MoodInstrumentScores(
    party: party,
    acoustic: acoustic,
    happy: happy,
    relaxed: relaxed,
    sad: 0,
    aggressive: 0,
    instrumentScoresJson: encodeInstrumentScores(instruments(instrumentScores)),
  );

  SongFamilyTagView view(
    TagFamily family,
    MoodInstrumentScores scores, [
    List<TagFamilyFix> fixes = const [],
  ]) => songFamilyTagView(family, scores, fixes, tuning);

  test('moods: the AI\'s, their order, and each score', () {
    final moods = view(TagFamily.mood, scores(party: 0.70, acoustic: 0.69, relaxed: 0.8));
    expect(moods.aiTags, ['relaxed', 'party']);
    expect(moods.tags, ['relaxed', 'party']);
    expect(moods.scoreByTag['acoustic'], 0.69);
    expect(moods.isFixed, isFalse);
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
    final song = scores(party: 0.9);
    final added = view(
      TagFamily.mood,
      song,
      familyFixesFor(1, TagFamily.mood, ['acoustic', 'sad', 'happy']),
    );
    expect(added.aiTags, ['happy', 'party']);
    expect(added.tags, ['happy', 'sad', 'acoustic']);
    expect(added.isFixed, isTrue);

    final cleared = view(TagFamily.mood, song, familyFixesFor(1, TagFamily.mood, const []));
    expect(cleared.tags, isEmpty);
    expect(cleared.isFixed, isTrue);

    // A fix of the other family changes nothing here.
    final other = view(TagFamily.mood, song, familyFixesFor(1, TagFamily.instrument, const []));
    expect(other.tags, ['happy', 'party']);
    expect(other.isFixed, isFalse);
  });

  test('"Not Party" from a label page marks the Mood row fixed; "No piano" does not mark its', () {
    TagFamilyFix remove(TagFamily family, String tag) =>
        TagFamilyFix(songId: 1, family: family, action: LabelFixAction.remove, value: tag);
    final song = scores(party: 0.9, instrumentScores: {'piano': 0.8});
    final moods = view(TagFamily.mood, song, [remove(TagFamily.mood, 'party')]);
    expect(moods.tags, ['happy']);
    expect(moods.isFixed, isTrue);
    final instrument = view(TagFamily.instrument, song, [remove(TagFamily.instrument, 'piano')]);
    expect(instrument.tags, isEmpty);
    expect(instrument.isFixed, isFalse);
  });

  test('a song without scores has nothing to show or add', () {
    for (final family in TagFamily.values) {
      final song = view(family, MoodInstrumentScores.none);
      expect(song.hasScores, isFalse);
      expect(song.tags, isEmpty);
    }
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

  test('labelDisplayName refuses Mood labels: the UI words them', () {
    expect(
      () => labelDisplayName(LabelKind.mood, 'happy'),
      throwsArgumentError,
    );
    expect(tagFamilyOf(LabelKind.instrument), TagFamily.instrument);
    expect(tagFamilyOf(LabelKind.style), isNull);
  });
}
