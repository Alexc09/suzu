import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/labels_repository.dart';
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
        similarSongCandidates(all[0], const StyleChoice(null), all, rareLanguageSongLimit: _limit),
        [2],
      );
    });

    test('style removed: also songs the AI put under its other group', () {
      final all = [facts(1, style: 'Electronic---Disco'), facts(2, style: 'Funk / Soul---Disco')];
      expect(
        similarSongCandidates(all[0], const StyleChoice(null), all, rareLanguageSongLimit: _limit),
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
      songId = (await seedSongs(db, [scannedSong(1, title: 'Made-up Song')])).single;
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
        final undo = await actions.apply(songId, const StyleChoice('Electronic---Ambient'));
        expect((await labels()).stylesBySongId[songId], {'Electronic---Ambient'});
        await undo();
        expect((await labels()).stylesBySongId[songId], {'Pop---K-pop', 'Pop---J-pop'});
      },
    );

    test('a second fix replaces the first, and its Undo goes back to the first', () async {
      await actions.apply(songId, const StyleChoice('Electronic---Ambient'));
      final undo = await actions.apply(songId, const StyleChoice('Rock---Punk'));
      expect((await labels()).stylesBySongId[songId], {'Rock---Punk'});
      await undo();
      expect((await labels()).stylesBySongId[songId], {'Electronic---Ambient'});
    });

    test('Instrumental also removes the language; Undo brings both back', () async {
      expect((await labels()).languageBySongId[songId], 'ko');
      final undo = await actions.apply(songId, const VoiceChoice(hasSinging: false));
      expect((await labels()).languageBySongId[songId], isNull);
      await undo();
      expect((await labels()).languageBySongId[songId], 'ko');
    });

    group('Undo on Song info ("Back to the AI\'s guess")', () {
      late LabelsRepository repository;
      late int instrumentalId;

      setUp(() async {
        repository = dataTestContainer(db).read(labelsRepositoryProvider);
        instrumentalId = (await seedSongs(db, [scannedSong(2)])).last;
        await seedAnalysis(
          db,
          instrumentalId,
          embedding: axisEmbedding(0, Random(2)),
          hasVocals: false,
          languageCode: null,
          languageProbability: null,
        );
      });

      Future<List<String>> fixesOf(int id) async => [
        for (final fix in await repository.fixesForSong(id))
          '${fix.field.name} ${fix.action.name} ${fix.value}',
      ];
      Future<bool> isSung(int id) async =>
          (await repository.labelsWithSingingInBackground()).singingSongIds.contains(id);

      test('on Style takes "Not K-pop" away too; undoing that brings both back', () async {
        await actions.apply(songId, const StyleChoice('Rock---Punk'));
        await repository.addFix(
          UserLabelFix(
            songId: songId,
            field: LabelField.style,
            action: LabelFixAction.remove,
            value: 'Pop---K-pop',
          ),
        );
        final before = await fixesOf(songId);
        final undo = await actions.backToAiGuess(songId, LabelField.style);
        expect((await labels()).stylesBySongId[songId], {'Pop---K-pop', 'Pop---J-pop'});
        await undo!();
        expect(await fixesOf(songId), before);
        expect((await labels()).stylesBySongId[songId], {'Rock---Punk'});
      });

      test('on Voice takes the language with it that made the song sung', () async {
        await actions.apply(instrumentalId, const LanguageChoice('ja'));
        expect(await isSung(instrumentalId), isTrue);
        final undo = await actions.backToAiGuess(instrumentalId, LabelField.vocals);
        expect(await isSung(instrumentalId), isFalse);
        expect((await labels()).languageBySongId[instrumentalId], isNull);
        await undo!();
        expect(await isSung(instrumentalId), isTrue);
        expect((await labels()).languageBySongId[instrumentalId], 'ja');
      });

      test('and its Undo keep the same fixes, their times and their order', () async {
        Future<void> add(LabelField field, LabelFixAction action, String value) => repository
            .addFix(UserLabelFix(songId: songId, field: field, action: action, value: value));
        await add(LabelField.style, LabelFixAction.set, 'Rock---Punk');
        await add(LabelField.vocals, LabelFixAction.set, VocalsValue.voice);
        await add(LabelField.style, LabelFixAction.remove, 'Pop---K-pop');
        final before = await repository.fixesForSong(songId);
        final undo = await actions.backToAiGuess(songId, LabelField.style);
        expect(await fixesOf(songId), ['vocals set voice']);
        await undo!();
        expect(await repository.fixesForSong(songId), before);
      });

      test('Undo leaves a field alone that was fixed anew since', () async {
        await actions.apply(songId, const StyleChoice('Rock---Punk'));
        final undo = await actions.backToAiGuess(songId, LabelField.style);
        await actions.apply(songId, const StyleChoice('Electronic---Ambient'));
        await undo!();
        expect(await fixesOf(songId), ['style clear null', 'style set Electronic---Ambient']);
      });

      test('Undo looks at the linked field too', () async {
        await actions.apply(instrumentalId, const LanguageChoice('ja'));
        final undo = await actions.backToAiGuess(instrumentalId, LabelField.language);
        await actions.apply(instrumentalId, const VoiceChoice(hasSinging: true));
        final fixedAnew = await repository.fixesForSong(instrumentalId);
        await undo!();
        expect(await repository.fixesForSong(instrumentalId), fixedAnew);
      });

      test('Undo works after a new fix of another field', () async {
        await actions.apply(songId, const StyleChoice('Rock---Punk'));
        final undo = await actions.backToAiGuess(songId, LabelField.style);
        await actions.apply(songId, const TempoChoice(120));
        await undo!();
        expect(await fixesOf(songId), ['style clear null', 'style set Rock---Punk', 'bpm set 120']);
      });

      test('a second fast tap has nothing to undo, the first one still has', () async {
        await actions.apply(songId, const StyleChoice('Rock---Punk'));
        final undos = await Future.wait([
          actions.backToAiGuess(songId, LabelField.style),
          actions.backToAiGuess(songId, LabelField.style),
        ]);
        expect(undos.nonNulls, hasLength(1));
        await undos.nonNulls.single();
        expect(await fixesOf(songId), ['style clear null', 'style set Rock---Punk']);
      });

      test('on Voice still does so after "Has singing" was picked again', () async {
        await actions.apply(instrumentalId, const LanguageChoice('ja'));
        await actions.apply(instrumentalId, const VoiceChoice(hasSinging: true));
        await actions.backToAiGuess(instrumentalId, LabelField.vocals);
        expect(await fixesOf(instrumentalId), isEmpty);
      });

      test('on Voice keeps a language that the user set apart from the voice', () async {
        // Set while the AI said the song is sung, so no "Has singing" came with it.
        await repository.addFix(
          UserLabelFix(
            songId: instrumentalId,
            field: LabelField.language,
            action: LabelFixAction.set,
            value: 'ja',
          ),
        );
        await actions.apply(songId, const TempoChoice(120));
        await actions.apply(instrumentalId, const VoiceChoice(hasSinging: true));
        await actions.backToAiGuess(instrumentalId, LabelField.vocals);
        expect(await fixesOf(instrumentalId), ['language set ja']);
      });

      test('on Voice keeps the language of a song that the AI calls sung', () async {
        await actions.apply(songId, const LanguageChoice('ja'));
        await actions.apply(songId, const VoiceChoice(hasSinging: true));
        await actions.backToAiGuess(songId, LabelField.vocals);
        expect(await fixesOf(songId), ['language set ja']);
      });
    });
  });
}
