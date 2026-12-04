import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/models.dart';

import 'platform_test_kit.dart';

void main() {
  late ManualTimers timers;
  late FakePlayerService player;
  late List<SongPlayEvent> playEvents;
  late List<PlayerState> states;

  setUp(() {
    timers = ManualTimers();
    player = FakePlayerService(periodicTimer: timers.create);
    playEvents = [];
    states = [];
    player.playEvents.listen(playEvents.add);
    player.states.listen(states.add);
  });

  tearDown(() => player.dispose());

  final threeSongs = [queueItem(1), queueItem(2), queueItem(3)];

  SongPlayEvent completed(int songId, int playedMs) => SongPlayEvent(
    songId: songId,
    playedMs: playedMs,
    outcome: SongPlayOutcome.completed,
  );
  SongPlayEvent skipped(int songId, int playedMs) => SongPlayEvent(
    songId: songId,
    playedMs: playedMs,
    outcome: SongPlayOutcome.skipped,
  );

  test('setQueue starts playing at the start index and position', () async {
    await player.setQueue(threeSongs, startIndex: 1, startPositionMs: 500);
    expect(player.state.isPlaying, isTrue);
    expect(player.state.currentIndex, 1);
    expect(player.state.currentSongId, 2);
    expect(player.state.positionMs, 500);
    expect(player.state.queueSongIds, [1, 2, 3]);
    await pumpEventQueue();
    expect(states.last, player.state);
  });

  test('setQueue rejects a start index outside the queue', () {
    expect(
      () => player.setQueue(threeSongs, startIndex: 3),
      throwsA(isA<RangeError>()),
    );
  });

  test('position moves 500 ms per tick only while playing', () async {
    await player.setQueue(threeSongs);
    timers.fire(2);
    expect(player.state.positionMs, 1000);
    await player.pause();
    expect(timers.isRunning, isFalse);
    timers.fire(4);
    expect(player.state.positionMs, 1000);
    await player.play();
    timers.fire();
    expect(player.state.positionMs, 1500);
  });

  test('a finished song moves to the next and reports completed', () async {
    await player.setQueue(threeSongs);
    timers.fire(ManualTimers.ticksFor(2000));
    expect(player.state.currentSongId, 2);
    expect(player.state.positionMs, 0);
    await pumpEventQueue();
    expect(playEvents, [completed(1, 2000)]);
  });

  test('with repeat off the queue ends after the last song', () async {
    await player.setQueue(threeSongs, startIndex: 2);
    timers.fire(ManualTimers.ticksFor(2000));
    expect(player.state.isPlaying, isFalse);
    expect(player.state.currentIndex, 2);
    expect(player.state.positionMs, 2000);
    expect(timers.isRunning, isFalse);
    await pumpEventQueue();
    expect(playEvents, [completed(3, 2000)]);

    await player.play();
    expect(player.state.isPlaying, isTrue);
    expect(player.state.positionMs, 0);
  });

  test('repeat all wraps from the last song to the first', () async {
    await player.setRepeatMode(RepeatMode.all);
    await player.setQueue(threeSongs, startIndex: 2);
    timers.fire(ManualTimers.ticksFor(2000));
    expect(player.state.currentIndex, 0);
    expect(player.state.isPlaying, isTrue);
  });

  test(
    'repeat one plays the same song again and counts it as completed',
    () async {
      await player.setRepeatMode(RepeatMode.one);
      await player.setQueue(threeSongs);
      timers.fire(ManualTimers.ticksFor(2000));
      expect(player.state.currentIndex, 0);
      await pumpEventQueue();
      expect(playEvents, [completed(1, 2000)]);
    },
  );

  test('skipToNext reports the time played as a skip', () async {
    await player.setQueue(threeSongs);
    timers.fire(2);
    await player.skipToNext();
    expect(player.state.currentSongId, 2);
    await pumpEventQueue();
    expect(playEvents, [skipped(1, 1000)]);
  });

  test('skipToNext on the last song does nothing unless repeat all', () async {
    await player.setQueue(threeSongs, startIndex: 2);
    await player.setRepeatMode(RepeatMode.one);
    await player.skipToNext();
    expect(player.state.currentIndex, 2);
    await player.setRepeatMode(RepeatMode.all);
    await player.skipToNext();
    expect(player.state.currentIndex, 0);
  });

  test('skipToPrevious restarts the song after 3 s, else goes back', () async {
    final longSongs = [
      queueItem(1, durationMs: 60000),
      queueItem(2, durationMs: 60000),
    ];
    await player.setQueue(longSongs, startIndex: 1);
    timers.fire(ManualTimers.ticksFor(4000));
    await player.skipToPrevious();
    expect(player.state.currentIndex, 1);
    expect(player.state.positionMs, 0);
    await player.skipToPrevious();
    expect(player.state.currentIndex, 0);
    await pumpEventQueue();
    // Restarting is not a skip; leaving the song is, with all its played time.
    expect(playEvents, [skipped(2, 4000)]);
  });

  test('pausing does not count toward the time played', () async {
    await player.setQueue(threeSongs);
    timers.fire();
    await player.pause();
    timers.fire(3);
    await player.skipToNext();
    await pumpEventQueue();
    expect(playEvents, [skipped(1, 500)]);
  });

  test(
    'replacing the queue counts the playing song as skipped only if it played',
    () async {
      await player.setQueue(threeSongs, playWhenReady: false);
      await player.setQueue([queueItem(9)]);
      timers.fire();
      await player.setQueue([queueItem(10)]);
      await pumpEventQueue();
      expect(playEvents, [skipped(9, 500)]);
    },
  );

  test('insertNext puts songs right after the current one', () async {
    await player.setQueue(threeSongs);
    await player.insertNext([queueItem(7), queueItem(8)]);
    expect(player.state.queueSongIds, [1, 7, 8, 2, 3]);
    expect(player.state.currentIndex, 0);
  });

  test('append to an empty queue makes the first song current', () async {
    await player.append([queueItem(5)]);
    expect(player.state.currentSongId, 5);
    expect(player.state.isPlaying, isFalse);
  });

  test('moveItem keeps the current song current', () async {
    await player.setQueue(threeSongs, startIndex: 1);
    await player.moveItem(0, 2);
    expect(player.state.queueSongIds, [2, 3, 1]);
    expect(player.state.currentSongId, 2);
    expect(player.state.currentIndex, 0);
    await player.moveItem(0, 2);
    expect(player.state.currentIndex, 2);
    await player.moveItem(0, 2);
    expect(player.state.queueSongIds, [1, 2, 3]);
    expect(player.state.currentIndex, 1);
  });

  test(
    'replaceUpcoming swaps the songs after the current one, which keeps playing',
    () async {
      await player.setQueue(threeSongs, startIndex: 1, startPositionMs: 500);
      await player.replaceUpcoming(2, [queueItem(7), queueItem(8)]);
      expect(player.state.queueSongIds, [1, 2, 7, 8]);
      expect(player.state.currentSongId, 2);
      expect(player.state.positionMs, 500);
      expect(player.state.isPlaying, isTrue);
      await pumpEventQueue();
      expect(playEvents, isEmpty);
      for (final fromIndex in [0, 1, 5]) {
        await expectLater(
          player.replaceUpcoming(fromIndex, [queueItem(9)]),
          throwsRangeError,
        );
      }
      expect(player.state.queueSongIds, [1, 2, 7, 8]);
    },
  );

  test(
    'replaceUpcoming on an empty queue makes the first song current',
    () async {
      await player.replaceUpcoming(0, [queueItem(5), queueItem(6)]);
      expect(player.state.queueSongIds, [5, 6]);
      expect(player.state.currentSongId, 5);
    },
  );

  test('removing an earlier song shifts the current index', () async {
    await player.setQueue(threeSongs, startIndex: 2);
    await player.removeItem(0);
    expect(player.state.queueSongIds, [2, 3]);
    expect(player.state.currentIndex, 1);
    expect(player.state.currentSongId, 3);
  });

  test('removing the current song plays the next one', () async {
    await player.setQueue(threeSongs);
    timers.fire();
    await player.removeItem(0);
    expect(player.state.currentSongId, 2);
    expect(player.state.isPlaying, isTrue);
    await pumpEventQueue();
    expect(playEvents, [skipped(1, 500)]);
  });

  test('removing the only song empties the player', () async {
    await player.setQueue([queueItem(1)]);
    await player.removeItem(0);
    expect(player.state.currentIndex, PlayerState.noIndex);
    expect(player.state.currentSongId, isNull);
    expect(player.state.isPlaying, isFalse);
  });

  test('an empty setQueue clears and stops', () async {
    await player.setQueue(threeSongs);
    await player.setQueue([]);
    expect(player.state, PlayerState.empty);
    expect(timers.isRunning, isFalse);
  });

  test('skipToIndex outside the queue throws', () async {
    await player.setQueue(threeSongs);
    expect(() => player.skipToIndex(5), throwsA(isA<RangeError>()));
  });
}
