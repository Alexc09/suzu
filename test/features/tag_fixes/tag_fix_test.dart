import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/tag_fixes/similar_songs.dart';
import 'package:music_player/features/tag_fixes/tag_fix.dart';
import 'package:music_player/features/tag_fixes/tag_fix_actions.dart';

import '../../data/test_kit.dart';

SimilarSongFacts facts(
  int id, {
  int? mix = 0,
  String folder = 'Music/A/',
  String? style = 'Pop---K-pop',
  String? language = 'km',
  bool isSung = true,
  bool hasLanguageFix = false,
}) => SimilarSongFacts(
  songId: id,
  mixIndex: mix,
  folder: folder,
  aiTopStyle: style,
  aiLanguageCode: language,
  aiLanguageProbability: 0.4,
  isSungAfterFixes: isSung,
  hasStyleFix: false,
  hasLanguageFix: hasLanguageFix,
);

final int _limit = const TagFixTuning().rareLanguageSongLimit;

void main() {
  group('similarSongCandidates', () {
    test('language removed: same mix, same raw guess, no language fix', () {
      final all = [
        facts(1),
        facts(2),
        facts(3, mix: 1),
        facts(4, hasLanguageFix: true),
        facts(5, language: 'ja'),
      ];
      expect(
        similarSongCandidates(
          all[0],
          const LanguageChoice(null),
          all,
          rareLanguageSongLimit: _limit,
        ),
        [2],
      );
    });

    test('Instrumental: only songs that still count as sung', () {
      final all = [facts(1), facts(2, isSung: false), facts(3)];
      expect(
        similarSongCandidates(
          all[0],
          const VoiceChoice(hasSinging: false),
          all,
          rareLanguageSongLimit: _limit,
        ),
        [3],
      );
    });

    test('common languages (30 or more guesses) offer nothing', () {
      final all = [for (var i = 0; i < _limit; i++) facts(i)];
      expect(
        similarSongCandidates(
          all[0],
          const LanguageChoice(null),
          all,
          rareLanguageSongLimit: _limit,
        ),
        isEmpty,
      );
    });

    test('style removed: same mix, same AI style and same folder', () {
      final all = [facts(1), facts(2), facts(3, folder: 'Music/B/')];
      expect(
        similarSongCandidates(
          all[0],
          const StyleChoice(null),
          all,
          rareLanguageSongLimit: _limit,
        ),
        [2],
      );
    });

    test('naming the right value offers nothing', () {
      final all = [facts(1), facts(2)];
      expect(
        similarSongCandidates(
          all[0],
          const StyleChoice('Pop---J-pop'),
          all,
          rareLanguageSongLimit: _limit,
        ),
        isEmpty,
      );
    });
  });

  group('TagFixActions with the in-memory database', () {
    late AppDatabase db;
    late TagFixActions actions;
    late int songId;

    setUp(() async {
      db = inMemoryDatabase();
      final container = dataTestContainer(db);
      addTearDown(container.dispose);
      actions = container.read(tagFixActionsProvider);
      songId = (await seedSongs(db, [
        scannedSong(1, title: 'Made-up Song'),
      ])).single;
      await seedAnalysis(
        db,
        songId,
        embedding: axisEmbedding(0, Random(1)),
        styles: const [('Pop---K-pop', 0.6), ('Pop---J-pop', 0.3)],
      );
    });
    tearDown(() => db.close());

    Future<LibraryLabels> labels() =>
        dataTestContainer(db).read(labelsRepositoryProvider).libraryLabels();

    test(
      'a style pick counts the song only under that style; Undo brings the AI styles back',
      () async {
        final undo = await actions.apply(
          songId,
          const StyleChoice('Electronic---Ambient'),
        );
        expect((await labels()).stylesBySongId[songId], {
          'Electronic---Ambient',
        });
        await undo();
        expect((await labels()).stylesBySongId[songId], {
          'Pop---K-pop',
          'Pop---J-pop',
        });
      },
    );

    test(
      'a second fix replaces the first, and its Undo goes back to the first',
      () async {
        await actions.apply(songId, const StyleChoice('Electronic---Ambient'));
        final undo = await actions.apply(
          songId,
          const StyleChoice('Rock---Punk'),
        );
        expect((await labels()).stylesBySongId[songId], {'Rock---Punk'});
        await undo();
        expect((await labels()).stylesBySongId[songId], {
          'Electronic---Ambient',
        });
      },
    );

    test(
      'Instrumental also removes the language; Undo brings both back',
      () async {
        expect((await labels()).languageBySongId[songId], 'ko');
        final undo = await actions.apply(
          songId,
          const VoiceChoice(hasSinging: false),
        );
        expect((await labels()).languageBySongId[songId], isNull);
        await undo();
        expect((await labels()).languageBySongId[songId], 'ko');
      },
    );
  });
}
