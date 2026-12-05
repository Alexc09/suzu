import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/play_recorder.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/repositories/play_history_repository.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/models.dart';

import '../data/test_kit.dart';

void main() {
  late AppDatabase db;
  late FakePlayerService player;
  late PlayRecorder recorder;
  late List<int> songIds;
  final clock = FixedClock(DateTime(2026, 3, 29, 12));

  setUp(() async {
    db = inMemoryDatabase();
    player = FakePlayerService(now: clock.call);
    songIds = await seedSongs(db, [scannedSong(1), scannedSong(2)]);
    recorder = PlayRecorder(
      player,
      PlayHistoryRepository(db, clock.asClock, const PlayTuning()),
    );
  });
  tearDown(() async {
    player.dispose();
    await db.close();
  });

  void waitInInbox(int songId, {int playedMs = seedPlayedMs}) =>
      player.addFinishedPlay(
        songId: songId,
        playedMs: playedMs,
        outcome: SongPlayOutcome.completed,
      );

  test('saves the waiting plays, then confirms them', () async {
    waitInInbox(songIds[0]);
    waitInInbox(songIds[1], playedMs: 4000);
    await recorder.saveWaitingPlays();
    final rows = await db.select(db.playEvents).get();
    expect(rows.map((row) => row.songId), unorderedEquals(songIds));
    expect(player.waitingPlays, isEmpty);
  });

  test('more plays than one take are all saved', () async {
    for (var i = 0; i < PlayRecorder.playsPerTake + 3; i++) {
      waitInInbox(songIds[i % 2]);
    }
    await recorder.saveWaitingPlays();
    expect(
      await db.select(db.playEvents).get(),
      hasLength(PlayRecorder.playsPerTake + 3),
    );
  });

  test(
    'a call during a save runs once more, so a new play is not left waiting',
    () async {
      waitInInbox(songIds[0]);
      final first = recorder.saveWaitingPlays();
      waitInInbox(songIds[1]);
      final second = recorder.saveWaitingPlays();
      await Future.wait([first, second]);
      expect(await db.select(db.playEvents).get(), hasLength(2));
      expect(player.waitingPlays, isEmpty);
    },
  );

  test('a failed save keeps the plays in the inbox for the next try', () async {
    waitInInbox(songIds[0]);
    await db.close();
    await expectLater(recorder.saveWaitingPlays(), throwsA(anything));
    expect(player.waitingPlays, hasLength(1));
  });

  test('songs played on the fake player arrive in the inbox', () async {
    await player.setQueue([
      for (final id in songIds)
        QueueItem(
          songId: id,
          mediaStoreId: id,
          uri: 'content://media/external/audio/media/$id',
          title: 'Song $id',
          artist: 'Artist A',
          album: 'Album A',
          durationMs: 200000,
        ),
    ]);
    await player.skipToNext();
    expect(player.waitingPlays.map((play) => play.songId), [songIds[0]]);
  });
}
