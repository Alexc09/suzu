import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/features/song_file/song_file_name.dart';
import 'package:music_player/features/song_file/song_file_state.dart';
import 'package:music_player/features/song_file/song_file_words.dart';
import 'package:music_player/platform/song_file_service.dart';

import 'song_file_kit.dart';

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

  test('an M4A has its kbps in the size note', () {
    final plan = planOf(extension: 'm4a', kbps: 256);
    expect(SongFileWords(l10n).sizeNote(plan), 'M4A, 256 kbps · 21.4 GB free');
  });

  test('only an M4A is too long; other types are too large for the storage', () {
    String messageOf(String fileName) => SongFileWords(l10n).failure(
      SongFileFailed(
        fileName: fileName,
        problem: SongFileProblem.tooLarge,
        triesAgainAtOnce: false,
      ),
      SongFileState(source: paperLanterns(), name: 'Mine'),
    );
    expect(messageOf('Mine.m4a'), 'This song is too long to save as an M4A.');
    for (final extension in ['mp3', 'flac', 'wav']) {
      expect(messageOf('Mine.$extension'), contains('too large for this storage'));
    }
  });

  test('numbers in the texts', () {
    expect(l10n.songFileNameTooLong(songFileNameMaxCharacters), contains('120 characters'));
    expect(l10n.songFileInsideEffects(4), '4 effects');
    expect(l10n.songFilePercent(37), '37%');
  });
}
