import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/features/song_file/song_file_name.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  test('the signs of a name are quoted and joined', () {
    const rules = SongFileNameRules(
      extension: 'mp3',
      taken: TakenFileNames.none(),
      editedWord: 'Edited',
    );
    final problem = rules.problemOf('AC/DC: live') as ForbiddenSignsInSongFileName;
    final signs = problem.signs.map(l10n.songFileNameSign).reduce(l10n.songFileNameSignAnd);
    expect(
      l10n.songFileNameSigns(signs),
      'Take out “/” and “:”. File names can’t have / \\ : * ? " < > |',
    );
  });

  test('the word behind the title can be in a file name', () {
    final rules = SongFileNameRules(
      extension: 'mp3',
      taken: const TakenFileNames.none(),
      editedWord: l10n.songFileEditedWord,
    );
    final name = rules.startName('Paper Lanterns');
    expect(name, 'Paper Lanterns (Edited)');
    expect(rules.problemOf(name), isNull);
  });

  test('numbers in the texts', () {
    expect(l10n.songFileNameTooLong(songFileNameMaxCharacters), contains('120 characters'));
    expect(l10n.songFileInsideEffects(4), '4 effects');
    expect(l10n.songFilePercent(37), '37%');
  });
}
