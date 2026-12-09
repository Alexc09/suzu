import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/logic/long_mix.dart';
import 'package:music_player/data/logic/smart_rule_matching.dart';
import 'package:music_player/data/logic/smart_rules.dart';
import 'package:music_player/data/logic/song_filter.dart';
import 'package:music_player/data/providers.dart';

import 'test_kit.dart';

/// Long files that hold many songs (design §1k). Every name here is made up.
void main() {
  const tuning = LongMixTuning();
  const minutes25 = 25 * 60 * 1000;

  LongFileGuess guess(String fileName, {int durationMs = minutes25, String title = ''}) =>
      longFileGuess(durationMs: durationMs, title: title, fileName: fileName, tuning: tuning);

  group('the rule', () {
    test('a mix is over 20 minutes AND has a mix word in its title or file name', () {
      expect(guess('Rainy Cafe Jazz Mix.mp3').isMix, isTrue);
      expect(guess('Rainy Cafe Jazz Mix.mp3').mixWord, 'Mix');
      expect(guess('song.mp3', title: 'Lofi BGM for work').mixWord, 'BGM');
      // Not over the limit: never a mix, never even a long file.
      final exactly20 = guess('Rainy Cafe Jazz Mix.mp3', durationMs: 20 * 60 * 1000);
      expect((exactly20.isLong, exactly20.isMix), (false, false));
      // Long, but no mix word: one piece (a long concerto).
      final concerto = guess('Made-up Composer - Piano Concerto No. 9.flac');
      expect((concerto.isLong, concerto.isMix), (true, false));
    });

    test('words are found anywhere in any case; "ost" only as a whole word', () {
      expect(guess('CalmingCityMix.mp3').mixWord, 'Mix');
      expect(guess('Made-up Show OST Compilation.mp3').isMix, isTrue);
      expect(guess('Made-up Show OST.mp3').mixWord, 'OST');
      expect(guess('The Most Ghostly Sonata.mp3').isMix, isFalse);
      expect(guess('夏のピアノメドレー【作業用】.webm').mixWord, 'メドレー');
      expect(guess('(playlist) 바다의 노래.mp3').mixWord, 'playlist');
      expect(guess('잔잔한 노래모음.mp3').mixWord, '모음');
      // The extension is not part of the name.
      expect(guess('Long Symphony.ost').isMix, isFalse);
    });

    test('the shipped tuning.json has the 20-minute limit and the tested word list', () {
      final result = Tuning.parse(File('assets/config/tuning.json').readAsStringSync());
      expect(result.problems, isEmpty);
      final shipped = result.tuning.longMixes;
      expect(shipped.minMinutes, 20);
      expect(shipped.mixWords, LongMixTuning.defaultMixWords);
      expect(shipped.wholeMixWords, ['ost']);
    });

    test("the user's answer always wins, and only a different answer counts as a fix", () {
      final mixGuess = guess('Rainy Cafe Jazz Mix.mp3');
      UserLabelFix answer(String value) => UserLabelFix(
        songId: 1,
        field: LabelField.longFile,
        action: LabelFixAction.set,
        value: value,
      );
      expect(userSaysMix(const []), isNull);
      final onePiece = LongFileState(
        guess: mixGuess,
        userSaysMix: userSaysMix([answer(LongFileValue.mix), answer(LongFileValue.onePiece)]),
      );
      expect((onePiece.isMix, onePiece.isFixed, onePiece.isShown), (false, true, true));
      final same = LongFileState(guess: mixGuess, userSaysMix: true);
      expect((same.isMix, same.isFixed), (true, false));
      expect(LongFileState.short.isShown, isFalse);
    });
  });

  group('library facts, filters and smart rules', () {
    late AppDatabase db;
    late List<int> ids;

    setUp(() async {
      db = inMemoryDatabase();
      ids = await seedSongs(db, [
        scannedSong(1, fileName: 'Rainy Cafe Jazz Mix.mp3', durationMs: minutes25),
        scannedSong(2, fileName: 'Made-up Composer - Sonata in Q.mp3', durationMs: minutes25),
        scannedSong(3, fileName: 'Short Song Mix.mp3'),
      ]);
      final random = Random(5);
      for (final id in ids) {
        await seedAnalysis(db, id, embedding: axisEmbedding(0, random), bpm: 128);
        await (db.update(db.songAnalysis)..where((a) => a.songId.equals(id))).write(
          const SongAnalysisCompanion(musicalKey: Value('C major')),
        );
      }
    });
    tearDown(() => db.close());

    Future<void> answer(int songId, String value) => db
        .into(db.labelFixes)
        .insert(
          LabelFixesCompanion.insert(
            songId: Value(songId),
            field: LabelField.longFile,
            action: LabelFixAction.set,
            value: Value(value),
            createdAt: DateTime(2026, 12, 9),
          ),
        );

    test('a mix has no tempo or key, so the Tempo filter and BPM / Key rules skip it', () async {
      final container = dataTestContainer(db);
      addTearDown(container.dispose);
      final facts = (await container.read(songFactsRepositoryProvider).libraryFacts())
          .factsBySongId;
      expect([for (final id in ids) facts[id]!.isMix], [true, false, false]);
      expect(facts[ids[0]]!.bpm, isNull);
      expect(facts[ids[0]]!.musicalKey, isNull);
      expect(facts[ids[1]]!.bpm, 128);

      final songs = await container.read(libraryRepositoryProvider).librarySongsByIds(ids);
      final library = SmartLibrary(
        songs: songs,
        labels: (await container.read(songFactsRepositoryProvider).libraryFacts()).labels,
        factsBySongId: facts,
      );
      List<int> matching(SmartRule rule) => songIdsMatchingSmartRule(rule, library);
      const bpmRule = SmartRule(field: SmartField.bpm, op: SmartOp.orMore, number: 100);
      const keyRule = SmartRule(field: SmartField.key, op: SmartOp.isAny, values: ['C major']);
      expect(matching(bpmRule), unorderedEquals([ids[1], ids[2]]));
      expect(matching(keyRule), unorderedEquals([ids[1], ids[2]]));
      // Rules on its blended tags still take it in.
      const styleRule = SmartRule(field: SmartField.style, op: SmartOp.isAny, values: ['K-pop']);
      expect(matching(styleRule), hasLength(3));

      const tempoFilter = FilterSelection(bpm: BpmRange(100, 140));
      final passing = [
        for (final song in songs)
          if (passesFilter(song, facts[song.id], null, tempoFilter)) song.id,
      ];
      expect(passing, unorderedEquals([ids[1], ids[2]]));
      expect(bpmBoundsOf(facts.values), const BpmRange(128, 128));
    });

    test("the user's answer and a tempo they set both win", () async {
      await answer(ids[0], LongFileValue.onePiece);
      await answer(ids[1], LongFileValue.mix);
      await db
          .into(db.labelFixes)
          .insert(
            LabelFixesCompanion.insert(
              songId: Value(ids[1]),
              field: LabelField.bpm,
              action: LabelFixAction.set,
              value: const Value('124'),
              createdAt: DateTime(2026, 12, 9),
            ),
          );
      final container = dataTestContainer(db);
      addTearDown(container.dispose);
      final repo = container.read(songFactsRepositoryProvider);
      final facts = (await repo.libraryFacts()).factsBySongId;
      expect((facts[ids[0]]!.isMix, facts[ids[0]]!.bpm), (false, 128));
      expect((facts[ids[1]]!.isMix, facts[ids[1]]!.bpm, facts[ids[1]]!.musicalKey), (
        true,
        124,
        null,
      ));
      expect(await repo.mixSongIds(), {ids[1]});
    });

    test('Home never builds "More like what you played" from a mix or suggests one', () async {
      final container = dataTestContainer(db);
      addTearDown(container.dispose);
      await seedPlay(db, ids[1], DateTime(2026, 12, 8));
      await seedPlay(db, ids[0], DateTime(2026, 12, 9)); // The newest play is the mix.
      final mixIds = await container.read(songFactsRepositoryProvider).mixSongIds();
      expect(mixIds, {ids[0]});
      final sound = container.read(soundRepositoryProvider);
      expect(await sound.newestPlayedSongWithSoundTags(), ids[0]);
      expect(await sound.newestPlayedSongWithSoundTags(excluding: mixIds), ids[1]);
      final similar = await sound.similarSongs(ids[1], 5, excluding: mixIds);
      expect([for (final s in similar) s.songId], [ids[2]]);
    });
  });
}
