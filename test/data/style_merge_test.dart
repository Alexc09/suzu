import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/data/logic/labels.dart';

SongLabelGuesses _guesses(int songId, List<String> styles) => SongLabelGuesses(
      songId: songId,
      styles: styles,
      styleScores: [for (final _ in styles) 0.5],
      hasVocals: false,
      languageCode: null,
      languageProbability: null,
    );

void main() {
  const tuning = LabelTuning();

  // Spec §6.7: "Two style names sit under two groups (Trip Hop, Ska); merge
  // their songs." Song 3 has both Trip Hop labels and must count once.
  final songs = [
    _guesses(1, ['Electronic---Trip Hop']),
    _guesses(2, ['Hip Hop---Trip Hop']),
    _guesses(3, ['Electronic---Trip Hop', 'Hip Hop---Trip Hop']),
    _guesses(4, ['Reggae---Ska']),
    _guesses(5, ['Rock---Ska', 'Pop---K-pop']),
  ];

  test('styles with the same short name count as one label, each song once',
      () {
    final labels = computeLibraryLabels(songs, const [], tuning);
    expect(labels.styleCounts, const [
      LabelCount(LabelKind.style, 'Electronic---Trip Hop', 3),
      LabelCount(LabelKind.style, 'Reggae---Ska', 2),
      LabelCount(LabelKind.style, 'Pop---K-pop', 1),
    ]);
  });

  test('songs of a merged style are found from either full label', () {
    final labels = computeLibraryLabels(songs, const [], tuning);
    expect(labels.songIdsWithStyle('Hip Hop---Trip Hop'), [1, 2, 3]);
    expect(labels.songIdsWithStyle('Electronic---Trip Hop'), [1, 2, 3]);
    expect(labels.styleCountFor('Rock---Ska'),
        const LabelCount(LabelKind.style, 'Reggae---Ska', 2));
  });

  test('hiding either full label hides the merged label', () {
    final labels = computeLibraryLabels(songs, const [
      UserLabelFix(
          songId: null,
          field: LabelField.style,
          action: LabelFixAction.hide,
          value: 'Hip Hop---Trip Hop'),
    ], tuning);
    expect([for (final c in labels.styleCounts) c.label],
        ['Reggae---Ska', 'Pop---K-pop']);
    expect(labels.allStyleCounts.first,
        const LabelCount(LabelKind.style, 'Electronic---Trip Hop', 3));
  });
}
