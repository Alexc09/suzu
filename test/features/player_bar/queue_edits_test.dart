import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/delete/song_deleter.dart';
import 'package:music_player/core/shuffle/shuffle_choice.dart';
import 'package:music_player/features/player_bar/queue_edits.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/fake_song_trash_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';

import 'player_test_kit.dart';

/// The fake player behind a bridge that takes a moment each way, as the real one does.
class _SlowBridgePlayer extends FakePlayerService {
  _SlowBridgePlayer({super.periodicTimer});

  bool isSlow = false;

  /// Fails the next insert, once.
  Object? insertFailure;

  Future<T> _send<T>(Future<T> Function() call) async {
    if (!isSlow) return call();
    await Future<void>.delayed(const Duration(milliseconds: 2));
    final answer = await call();
    await Future<void>.delayed(const Duration(milliseconds: 2));
    return answer;
  }

  @override
  Future<PlayerState> getState() => _send(super.getState);

  @override
  Future<void> setQueue(
    List<QueueItem> items, {
    int startIndex = 0,
    int startPositionMs = 0,
    bool playWhenReady = true,
    int? openedFileId,
  }) => _send(
    () => super.setQueue(
      items,
      startIndex: startIndex,
      startPositionMs: startPositionMs,
      playWhenReady: playWhenReady,
      openedFileId: openedFileId,
    ),
  );

  @override
  Future<void> insertNext(List<QueueItem> items) => _send(() {
    final failure = insertFailure;
    insertFailure = null;
    if (failure != null) throw failure;
    return super.insertNext(items);
  });

  @override
  Future<void> append(List<QueueItem> items) => _send(() => super.append(items));

  @override
  Future<void> moveItem(int from, int to) => _send(() => super.moveItem(from, to));

  @override
  Future<void> removeItem(int index) => _send(() => super.removeItem(index));

  @override
  Future<void> replaceUpcoming(int fromIndex, List<QueueItem> items) =>
      _send(() => super.replaceUpcoming(fromIndex, items));

  @override
  Future<void> replaceRange(int fromIndex, int toIndex, List<QueueItem> items) =>
      _send(() => super.replaceRange(fromIndex, toIndex, items));

  @override
  Future<void> replaceAroundCurrent(
    int currentIndex, {
    required List<QueueItem> before,
    required int fromIndex,
    required List<QueueItem> upcoming,
  }) => _send(
    () => super.replaceAroundCurrent(
      currentIndex,
      before: before,
      fromIndex: fromIndex,
      upcoming: upcoming,
    ),
  );
}

/// The next song begins just before a song is moved: the queue was read a moment ago.
class _NextSongPlayer extends FakePlayerService {
  _NextSongPlayer({super.periodicTimer});

  int songsThatBegin = 0;

  @override
  Future<void> moveItem(int from, int to) async {
    for (; songsThatBegin > 0; songsThatBegin--) {
      await skipToNext();
    }
    return super.moveItem(from, to);
  }
}

void main() {
  test(
    'Play next while the next song begins: right after the song that plays now, with Undo',
    () async {
      for (final begun in [0, 1, 2]) {
        late _NextSongPlayer player;
        final h = await PlayerHarness.start(
          songCount: 9,
          player: (timers) => player = _NextSongPlayer(periodicTimer: timers),
        );
        await h.controller.restored;
        final list = h.songIds.sublist(0, 9);
        await h.controller.playSongs(list, listName: 'Road trip');
        player.songsThatBegin = begun;
        final undo = await h.controller.playNext(list[7]);
        final current = player.state.currentIndex;
        expect(h.queue[current], list[begun], reason: 'still plays');
        expect(h.queue[current + 1], list[7]);
        expect(h.session.addedByYouSongIds, {list[7]});
        await undo();
        expect(h.queue, list);
        expect(h.queue[player.state.currentIndex], list[begun]);
        await h.dispose();
      }
    },
  );

  test('edits run one after another, also after one that failed', () async {
    final edits = QueueEdits();
    final log = <String>[];
    Future<void> edit(String name, {bool isFailing = false}) => edits.run(() async {
      log.add('$name starts');
      await Future<void>.delayed(Duration.zero);
      log.add('$name ends');
      if (isFailing) throw StateError(name);
    });
    final a = edit('a', isFailing: true);
    final b = edit('b');
    await expectLater(a, throwsStateError);
    await b;
    await edit('c');
    expect(log, ['a starts', 'a ends', 'b starts', 'b ends', 'c starts', 'c ends']);
  });

  group('while the queue is being reordered', () {
    late PlayerHarness h;
    late _SlowBridgePlayer player;
    late List<int> ids;
    late List<int> list;

    setUp(() async {
      h = await PlayerHarness.start(
        songCount: 20,
        player: (timers) => player = _SlowBridgePlayer(periodicTimer: timers),
        overrides: [songTrashServiceProvider.overrideWithValue(FakeSongTrashService())],
      );
      await h.controller.restored;
      ids = h.songIds;
      list = ids.sublist(0, 10);
      await h.controller.playSongs(list, listName: 'Road trip');
      player.isSlow = true;
    });
    tearDown(() => h.dispose());

    /// Starts a shuffle, and [edit] some milliseconds later, at every moment of the shuffle.
    Future<void> atEveryMoment(
      Future<void> Function() edit,
      void Function(String moment) check,
    ) async {
      for (var wait = 0; wait <= 12; wait++) {
        await h.controller.playSongs(list, listName: 'Road trip');
        final shuffle = h.controller.setShuffle(ShuffleKind.random);
        await Future<void>.delayed(Duration(milliseconds: wait));
        await edit();
        await shuffle;
        check('$wait ms after the shuffle');
      }
    }

    test('Play next is not lost', () async {
      await atEveryMoment(() => h.controller.playNext(ids[15]), (moment) {
        expect(h.queue[1], ids[15], reason: moment);
        expect(h.queue, unorderedEquals([...list, ids[15]]), reason: moment);
      });
    });

    test('Add to end of queue is not lost', () async {
      await atEveryMoment(() => h.controller.addToEnd(ids[15]), (moment) {
        expect(h.queue, unorderedEquals([...list, ids[15]]), reason: moment);
      });
    });

    test('Remove takes out the song that was tapped', () async {
      late int tapped;
      await atEveryMoment(() {
        tapped = h.queue[4];
        return h.controller.removeAt(4);
      }, (moment) => expect(h.queue, unorderedEquals([...list]..remove(tapped)), reason: moment));
    });

    test('Delete from phone takes out the deleted song only', () async {
      final deleter = h.container.read(songDeleterProvider);
      for (var wait = 0; wait <= 12; wait++) {
        await h.controller.playSongs(list, listName: 'Road trip');
        final shuffle = h.controller.setShuffle(ShuffleKind.random);
        await Future<void>.delayed(Duration(milliseconds: wait));
        final outcome = await deleter.delete([list[5]]) as SongsDeleted;
        await shuffle;
        expect(h.queue, unorderedEquals([...list]..removeAt(5)), reason: '$wait ms');
        await deleter.undo(outcome.deleted);
      }
    });

    test('two songs added at once both stay', () async {
      await Future.wait([h.controller.playNext(ids[15]), h.controller.playNext(ids[16])]);
      expect(h.queue.take(3), [list.first, ids[16], ids[15]]);
      expect(h.queue, hasLength(12));
    });

    test('an edit that fails does not stop the ones after it', () async {
      player.insertFailure = StateError('The player is gone');
      final failed = h.controller.playNext(ids[15]);
      final next = h.controller.playNext(ids[16]);
      await expectLater(failed, throwsStateError);
      await next;
      expect(h.queue.take(2), [list.first, ids[16]]);
      expect(h.session.addedByYouSongIds, {ids[16]});
    });

    test('the first song removed twice by a double tap goes once', () async {
      await Future.wait([h.controller.removeAt(3), h.controller.removeAt(3)]);
      expect(h.queue, [...list]..removeAt(3));
    });
  });
}
