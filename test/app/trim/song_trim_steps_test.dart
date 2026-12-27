import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/trim/song_trim_steps.dart';
import 'package:music_player/app/wiring/song_loudness_sync.dart';
import 'package:music_player/data/chords/library_progressions_repository.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/lyrics/lyrics_providers.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/queries/library_chords_queries.dart';
import 'package:music_player/features/player_bar/song_queue_items.dart';
import 'package:music_player/features/trim_song/trim_selection.dart';
import 'package:music_player/features/trim_song/trim_view_model.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/fake_song_lyrics_service.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/fake_trim_service.dart';
import 'package:music_player/platform/models.dart' show ChordModel;
import 'package:music_player/platform/providers.dart';
import 'package:music_player/platform/trim_service.dart';

import '../../data/chords/library_progressions_kit.dart';
import '../../data/test_kit.dart';

void main() {
  late AppDatabase db;
  late FakePlayerService player;
  late FakeSoundService sound;
  late ProviderContainer container;
  late List<int> ids;

  setUp(() async {
    db = inMemoryDatabase();
    player = FakePlayerService();
    sound = FakeSoundService();
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        playerServiceProvider.overrideWithValue(player),
        soundServiceProvider.overrideWithValue(sound),
      ],
    );
    ids = await seedSongs(db, [scannedSong(1, durationMs: 200000), scannedSong(2)]);
  });
  tearDown(() async {
    container.dispose();
    player.dispose();
    sound.dispose();
    await db.close();
  });

  SongTrimSteps steps() => container.read(songTrimStepsProvider);

  Future<void> playQueue(List<int> songIds, int startIndex) async {
    final songs = await container.read(libraryRepositoryProvider).songsByIds(songIds);
    await player.setQueue([
      for (final song in songsInOrder(songIds, songs)) queueItemForSong(song),
    ], startIndex: startIndex);
  }

  test('the playing song is skipped before its file changes', () async {
    await playQueue(ids, 0);
    await steps().releaseSong(ids[0]);
    final state = await player.getState();
    expect((state.currentSongId, state.isPlaying), (ids[1], true));
  });

  /// Trims [songId] through the page's view model.
  Future<TrimOutcome> trim(int songId, FakeTrimService files) async {
    final withFiles = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        playerServiceProvider.overrideWithValue(player),
        soundServiceProvider.overrideWithValue(sound),
        trimServiceProvider.overrideWithValue(files),
        lyricsFilesServiceProvider.overrideWithValue(FakeSongLyricsService()),
        trimSongSeamsOverride(),
      ],
    );
    addTearDown(withFiles.dispose);
    final page = trimSongViewModelProvider(songId);
    withFiles.listen(page, (_, _) {});
    while (withFiles.read(page).view != TrimPageView.ready) {
      await pumpEventQueue();
    }
    final viewModel = withFiles.read(page.notifier)..dragEdge(TrimEdge.start, 5000);
    return (await viewModel.save())!.outcome;
  }

  FakeTrimService songFiles({TrimProblem? problem}) => FakeTrimService(
    files: {
      for (final id in [1, 2])
        id: const TrimFileInfo(fileType: 'mp3', isSupported: true, durationMs: 200000),
    },
  )..nextProblem = problem;

  test('a no to Android’s question, or a cut that fails, never touches the player', () async {
    await playQueue(ids, 0);
    await player.seekTo(60000);
    for (final problem in [TrimProblem.accessDenied, TrimProblem.verifyFailed]) {
      final commandsBefore = player.commandCount;
      expect((await trim(ids[0], songFiles(problem: problem))).problem, problem);
      expect(player.commandCount, commandsBefore);
      final state = player.state;
      expect((state.currentSongId, state.positionMs, state.isPlaying), (ids[0], 60000, true));
    }
  });

  for (final index in [0, 1]) {
    for (final isPlaying in [true, false]) {
      final name = index == 0 ? 'with a next song' : 'the last song';
      test('a write that fails: back to the song, $name, playing $isPlaying', () async {
        await playQueue(ids, index);
        await player.seekTo(60000);
        if (!isPlaying) await player.pause();
        await trim(ids[index], songFiles(problem: TrimProblem.writeFailed));
        final state = await player.getState();
        expect(
          (state.currentSongId, state.positionMs, state.isPlaying),
          (ids[index], 60000, isPlaying),
        );
      });
    }
  }

  test('a saved trim leaves the player on the next song', () async {
    await playQueue(ids, 0);
    expect((await trim(ids[0], songFiles())).isSaved, isTrue);
    expect((await player.getState()).currentSongId, ids[1]);
  });

  test('a song the user chose during the write stays', () async {
    ids.addAll(await seedSongs(db, [scannedSong(3)]));
    final queue = ids.toSet().toList();
    await playQueue(queue, 0);
    final goBack = await steps().releaseSong(queue[0]);
    await player.skipToIndex(2);
    await goBack();
    expect((await player.getState()).currentIndex, 2);
  });

  test('the playing song is paused when it is the last one, then set again at its start', () async {
    await playQueue(ids, 1);
    await steps().releaseSong(ids[1]);
    expect((await player.getState()).isPlaying, isFalse);
    await steps().afterTrim(
      ids[1],
      const TrimOutcome(durationMs: 150000, sizeBytes: 3000000, dateModifiedSec: 1700000500),
    );
    final state = await player.getState();
    expect((state.currentSongId, state.positionMs, state.isPlaying), (ids[1], 0, false));
    expect(state.queueSongIds, ids);
    // The queue was set again with the new length, so the player reads the cut file.
    expect(player.queue[1].durationMs, 150000);
  });

  test('another song playing is left alone', () async {
    await playQueue(ids, 1);
    await steps().releaseSong(ids[0]);
    expect((await player.getState()).currentSongId, ids[1]);
  });

  test(
    'after a trim the row has the new length and BPM/key and loudness are measured again',
    () async {
      await seedAnalysis(db, ids[0], embedding: Float32List(4), source: AnalysisSource.phone);
      await db.analysisQueries.updateAll({
        ids[0]: const SongAnalysisCompanion(tempoKeyVersion: Value(1), loudnessVersion: Value(1)),
      });
      await steps().afterTrim(
        ids[0],
        const TrimOutcome(durationMs: 150000, sizeBytes: 3000000, dateModifiedSec: 1700000500),
      );
      final song = (await container.read(libraryRepositoryProvider).songsByIds([ids[0]])).single;
      expect(
        (song.durationMs, song.sizeBytes, song.dateModifiedSec),
        (150000, 3000000, 1700000500),
      );
      final analysis = (await db.analysisQueries.analysisFor(ids[0]))!;
      expect((analysis.tempoKeyVersion, analysis.loudnessVersion), (0, 0));
      expect(await db.analysisQueries.presentMediaStoreIdsNeedingLoudness(1), [1]);
      expect(await db.analysisQueries.presentPhoneMediaStoreIdsNeedingTempoKey(1), [1]);
    },
  );

  test(
    'after a trim the whole song\'s loudness is gone, before the player reads the file',
    () async {
      await seedAnalysis(db, ids[0], embedding: Float32List(4), loudnessLufs: -20);
      container.read(songLoudnessSyncProvider); // The main shell does.
      await pumpEventQueue();
      expect(sound.measuredLoudness, {1: -20});
      await playQueue(ids, 0);
      final loudnessAtReload = <Map<int, double>>[];
      final states = player.states.listen((_) => loudnessAtReload.add({...sound.measuredLoudness}));
      await steps().afterTrim(
        ids[0],
        const TrimOutcome(durationMs: 150000, sizeBytes: 3000000, dateModifiedSec: 1700000500),
      );
      await pumpEventQueue();
      await states.cancel();
      expect(loudnessAtReload, isNotEmpty);
      expect(loudnessAtReload, everyElement(isEmpty));
      expect((await db.analysisQueries.analysisFor(ids[0]))!.loudnessLufs, isNull);
      expect(await db.analysisQueries.presentMediaStoreIdsNeedingLoudness(1), contains(1));
    },
  );

  for (final cutMs in [100, 900, 2000]) {
    test('after a cut of $cutMs ms the chords and their progressions are gone', () async {
      for (final id in ids) {
        for (final model in ChordModel.values) {
          await seedChords(db, id, 'C G Am F C G Am F', model: model);
        }
      }
      await container.read(libraryProgressionsRepositoryProvider).bringUpToDate();
      Future<Set<int>> withProgressions() async => {
        for (final row in await db.select(db.songProgressionResults).get()) row.songId,
      };
      expect(await withProgressions(), ids.toSet());
      await steps().afterTrim(
        ids[0],
        TrimOutcome(durationMs: 200000 - cutMs, sizeBytes: 3000000, dateModifiedSec: 1700000500),
      );
      final left = {for (final row in await db.select(db.songChordResults).get()) row.songId};
      expect(left, {ids[1]});
      expect(await withProgressions(), {ids[1]});
      expect((await db.songsWithChordModels()).first.models, isEmpty);
    });
  }
}
