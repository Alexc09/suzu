import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/features/styles/label_picker_sheet.dart';
import 'package:music_player/features/styles/label_row.dart';
import 'package:music_player/features/styles/styles_state.dart';

/// Sound and Instrument labels on the Styles tab and in Pick labels. Electronic is both a
/// Sound tag and a style group, so every label carries its kind.
void main() {
  final l10n = AppLocalizationsEn();
  const electronicSound = LabelKey(LabelKind.sound, 'electronic');
  const electronicStyle = LabelKey(LabelKind.style, 'Electronic---Electronic');
  const electro = LabelKey(LabelKind.style, 'Electronic---Electro');
  const electroHouse = LabelKey(LabelKind.style, 'Electronic---Electro House');

  final labels = computeLibraryLabels(
    [
      for (var id = 1; id <= 4; id++)
        SongLabelGuesses(
          songId: id,
          styles: [
            if (id <= 2) 'Electronic---Electro House',
            if (id == 3) 'Electronic---Electro',
          ],
          styleScores: [if (id <= 3) 0.6],
          hasVocals: false,
          languageCode: null,
          languageProbability: null,
          soundInstrument: SoundInstrumentScores(
            electronic: 0.9,
            party: id == 1 ? 0.8 : 0.1,
            instrumentScoresJson: id == 1 ? '{"piano": 0.9}' : null,
          ),
        ),
    ],
    const [],
    const LabelTuning(),
  );

  StylesState state({Map<LabelKey, int> hidden = const {}}) => StylesState(
    songCount: 4,
    analysedSongCount: 4,
    labels: labels,
    countByLabel: {...countAllLabels(labels), electronicStyle: 1},
    pinned: const [],
    hiddenFixIdByLabel: hidden,
    removedByLabel: const {},
  );

  test('Sound and Instrument labels count songs after the rules', () {
    final counts = countAllLabels(labels);
    expect(counts[electronicSound], 4);
    expect(counts[const LabelKey(LabelKind.sound, 'party')], 1);
    expect(counts[const LabelKey(LabelKind.instrument, 'piano')], 1);
    expect(state().songIdsOf(electronicSound), [1, 2, 3, 4]);
    expect(state().songIdsOf(const LabelKey(LabelKind.sound, 'party')), [1]);
    expect(state().visible(LabelKind.sound).map((l) => l.key.label), [
      'electronic',
      'party',
    ]);
  });

  test(
    '"elec" finds Electronic [Sound] first, then Electro House, Electro',
    () {
      final found = [
        for (final hit in searchLabels(state(), 'elec', l10n)) hit.key,
      ];
      expect(found.take(3), [electronicSound, electroHouse, electro]);
      expect(found, contains(electronicStyle));
    },
  );

  test('markers tell Electronic the sound from Electronic the style', () {
    expect(labelName(l10n, electronicSound), 'Electronic');
    expect(labelName(l10n, electronicStyle), 'Electronic');
    expect(labelKindText(l10n, electronicSound.kind), 'Sound');
    expect(labelKindText(l10n, electronicStyle.kind), 'Style');
    expect(labelKindText(l10n, LabelKind.instrument), 'Instrument');
    expect(
      labelMetaText(l10n, electronicSound, 149, isAnalysing: false),
      'Sound · 149 songs',
    );
    expect(
      labelMetaText(l10n, electronicStyle, 3, isAnalysing: false),
      'Electronic · 3 songs',
    );
    expect(
      labelName(l10n, const LabelKey(LabelKind.instrument, 'violin')),
      'Violin',
    );
  });
}
