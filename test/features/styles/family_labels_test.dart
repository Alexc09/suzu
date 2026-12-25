import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/features/styles/label_picker_sheet.dart';
import 'package:music_player/features/styles/label_row.dart';
import 'package:music_player/features/styles/styles_state.dart';

/// Mood and Instrument labels on the Styles tab and in Pick labels. Acoustic is both a mood and a
/// style, so every label carries its kind.
void main() {
  final l10n = AppLocalizationsEn();
  const acousticMood = LabelKey(LabelKind.mood, 'acoustic');
  const acousticStyle = LabelKey(LabelKind.style, 'Rock---Acoustic');

  final labels = computeLibraryLabels(
    [
      for (var id = 1; id <= 4; id++)
        SongLabelGuesses(
          songId: id,
          styles: [if (id <= 2) 'Electronic---Electro House', if (id == 3) 'Electronic---Electro'],
          styleScores: [if (id <= 3) 0.6],
          hasVocals: false,
          languageCode: null,
          languageProbability: null,
          scores: MoodInstrumentScores(
            relaxed: 0.2,
            acoustic: 0.9,
            party: id == 1 ? 0.8 : 0.1,
            instrumentScoresJson: id == 1 ? '{"piano": 0.9}' : null,
          ),
        ),
    ],
    const [],
    const LabelTuning(),
  );

  StylesState state({Map<LabelKey, List<int>> hidden = const {}}) => StylesState(
    songCount: 4,
    analysedSongCount: 4,
    labels: labels,
    countByLabel: {...countAllLabels(labels), acousticStyle: 1},
    pinned: const [],
    hiddenFixIdsByLabel: hidden,
    removedByLabel: const {},
  );

  test('Mood and Instrument labels count songs after the rules', () {
    final counts = countAllLabels(labels);
    expect(counts[acousticMood], 4);
    expect(counts[const LabelKey(LabelKind.mood, 'party')], 1);
    expect(counts[const LabelKey(LabelKind.instrument, 'piano')], 1);
    expect(state().songIdsOf(acousticMood), [1, 2, 3, 4]);
    expect(state().songIdsOf(const LabelKey(LabelKind.mood, 'party')), [1]);
    expect(state().visible(LabelKind.mood, nameOf: (key) => key.label).map((l) => l.key.label), [
      'relaxed',
      'acoustic',
      'party',
    ]);
  });

  test('Pick labels finds the mood and the style of the same name', () {
    final found = [for (final hit in searchLabels(state(), 'acou', l10n)) hit.key];
    expect(found, [acousticMood, acousticStyle]);
  });

  test('a style names its genre in plain words, and is found by both names of it', () {
    const score = LabelKey(LabelKind.style, 'Stage & Screen---Score');
    expect(labelMetaText(l10n, score, 3, isAnalysing: false), 'Film, games and stage · 3 songs');
    expect(score.styleGroup, 'Stage & Screen');
    final withScore = StylesState(
      songCount: 4,
      analysedSongCount: 4,
      labels: labels,
      countByLabel: {score: 3},
      pinned: const [],
      hiddenFixIdsByLabel: const {},
      removedByLabel: const {},
    );
    for (final typed in ['film, games', 'stage & screen']) {
      expect([for (final hit in searchLabels(withScore, typed, l10n)) hit.key], [score]);
    }
  });

  test('markers tell Acoustic the mood from Acoustic the style', () {
    expect(labelName(l10n, acousticMood), 'Acoustic');
    expect(labelName(l10n, acousticStyle), 'Acoustic');
    expect(labelKindText(l10n, acousticMood.kind), 'Mood');
    expect(labelKindText(l10n, acousticStyle.kind), 'Style');
    expect(labelKindText(l10n, LabelKind.instrument), 'Instrument');
    expect(labelMetaText(l10n, acousticMood, 149, isAnalysing: false), 'Mood · 149 songs');
    expect(labelMetaText(l10n, acousticStyle, 3, isAnalysing: false), 'Rock · 3 songs');
    expect(labelName(l10n, const LabelKey(LabelKind.instrument, 'violin')), 'Violin');
  });
}
