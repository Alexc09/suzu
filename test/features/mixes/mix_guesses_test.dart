import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/features/mixes/mix_guesses.dart';

void main() {
  // Songs 1–10: K-pop on 1–5 (5 songs), Trance on 1–4 (4 songs), Ballad on 6–10 (5 songs),
  // Korean on 1–6 (6 songs), Japanese on 7–10 (4 songs).
  final labels = LibraryLabels(
    stylesBySongId: {
      for (var id = 1; id <= 10; id++)
        id: {
          if (id <= 5) 'Pop---K-pop',
          if (id <= 4) 'Electronic---Trance',
          if (id >= 6) 'Pop---Ballad',
        },
    },
    languageBySongId: {
      for (var id = 1; id <= 10; id++) id: id <= 6 ? 'ko' : 'ja',
    },
    styleCounts: const [],
    languageCounts: const [],
  );
  final allSongs = [for (var id = 1; id <= 10; id++) id];

  test(
    'only labels on at least minSongs songs count: 5 songs pass at 5, 4 do not',
    () {
      final guesses = mixGuesses(allSongs, labels, minSongs: 5);
      expect(
        [for (final g in guesses.styles) g.label],
        ['Pop---Ballad', 'Pop---K-pop'],
      );
      expect(guesses.languages, [const MixGuess(LabelKind.language, 'ko', 6)]);
    },
  );

  test('lowering minSongs to 4 lets the 4-song labels in', () {
    final guesses = mixGuesses(allSongs, labels, minSongs: 4);
    expect(
      [for (final g in guesses.styles) g.label],
      ['Pop---Ballad', 'Pop---K-pop', 'Electronic---Trance'],
    );
    expect(guesses.languages, [
      const MixGuess(LabelKind.language, 'ko', 6),
      const MixGuess(LabelKind.language, 'ja', 4),
    ]);
  });

  test('most songs first, ties by label', () {
    final guesses = mixGuesses(allSongs, labels, minSongs: 1);
    expect(guesses.styles, const [
      MixGuess(LabelKind.style, 'Pop---Ballad', 5),
      MixGuess(LabelKind.style, 'Pop---K-pop', 5),
      MixGuess(LabelKind.style, 'Electronic---Trance', 4),
    ]);
  });

  test('counts only the songs of the mix, and names labels for people', () {
    final guesses = mixGuesses([1, 2, 3, 4, 5, 6], labels, minSongs: 5);
    expect(guesses.styles, const [MixGuess(LabelKind.style, 'Pop---K-pop', 5)]);
    expect(guesses.styles.single.displayName, 'K-pop');
    expect(guesses.languages.single.displayName, 'Korean');
  });

  test('songs without labels add nothing', () {
    final guesses = mixGuesses([99, 100], labels, minSongs: 1);
    expect(guesses.styles, isEmpty);
    expect(guesses.languages, isEmpty);
  });
}
