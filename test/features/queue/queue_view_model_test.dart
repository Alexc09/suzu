import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/shuffle/shuffle_choice.dart';
import 'package:music_player/features/player_bar/player_controller.dart';
import 'package:music_player/features/queue/queue_view_model.dart';

import '../player_bar/player_test_kit.dart';
import 'queue_test_kit.dart';

void main() {
  late PlayerHarness h;
  late List<int> ids;

  Future<void> start({int? pageSize}) async {
    h = await startQueueHarness(pageSize: pageSize);
    ids = h.songIds;
    h.container.listen(queueViewModelProvider, (_, _) {});
    addTearDown(h.dispose);
  }

  QueueViewState state() => h.container.read(queueViewModelProvider)!;
  QueueViewModel viewModel() => h.container.read(queueViewModelProvider.notifier);
  List<int> songIdsOf(List<QueueEntry> entries) => [for (final e in entries) e.song.id];

  /// Plays 10 songs from the first, then Play next on songs 8 and 7: the queue is
  /// [0, 6, 7, 1, 2, 3, 4, 5, 8, 9] (by seed position) with 6 and 7 "Added by you".
  Future<void> playWithTwoAdded() async {
    await h.controller.playSongs(ids, listName: 'Rainy Day Mix');
    await h.controller.playNext(ids[7]);
    await h.controller.playNext(ids[6]);
    await pumpEventQueue();
  }

  test('an empty queue has no current song and no groups', () async {
    await start();
    await pumpEventQueue();
    expect(state().current, isNull);
    expect(state().isEmpty, isTrue);
    expect(state().hiddenUpNextCount, 0);
  });

  test('a queue that empties while open shows the empty state', () async {
    await start();
    await h.controller.playSongs(ids.sublist(0, 2), listName: 'Rainy Day Mix');
    await pumpEventQueue();
    expect(state().current?.id, ids[0]);

    await h.player.setQueue(const []);
    await pumpEventQueue();
    expect(state().current, isNull);
    expect(state().isEmpty, isTrue);
    expect(state().hiddenUpNextCount, 0);
  });

  test('splits the Added by you run from Up next', () async {
    await start();
    await playWithTwoAdded();
    expect(state().current?.id, ids[0]);
    expect(state().isPlaying, isTrue);
    expect(songIdsOf(state().addedByYou), [ids[6], ids[7]]);
    expect([for (final e in state().addedByYou) e.queueIndex], [1, 2]);
    // The group heading says "Added by you"; its rows carry no tag of their own.
    expect(state().addedByYou.any((e) => e.hasAddedTag), isFalse);
    // Default page size 30: all 7 other songs show.
    expect(songIdsOf(state().upNext), [
      for (final i in [1, 2, 3, 4, 5, 8, 9]) ids[i],
    ]);
    expect(state().upNext.first.queueIndex, 3);
    expect(state().upNext.any((e) => e.hasAddedTag), isFalse);
    expect(state().hiddenUpNextCount, 0);
  });

  test('Up next shows the tuned page size and Show more adds that many', () async {
    await start(pageSize: 3);
    expect(viewModel().pageSize, 3);
    await playWithTwoAdded();
    expect(songIdsOf(state().upNext), [ids[1], ids[2], ids[3]]);
    expect(state().hiddenUpNextCount, 4);

    viewModel().showMore();
    expect(state().upNext, hasLength(6));
    expect(songIdsOf(state().upNext), [
      for (final i in [1, 2, 3, 4, 5, 8]) ids[i],
    ]);
    expect(state().hiddenUpNextCount, 1);
  });

  test('playAt and move go to the player', () async {
    await start();
    await playWithTwoAdded();

    final shown = state().upNext;
    await viewModel().move(shown[0], above: shown.sublist(1, 3), below: shown.sublist(3));
    await pumpEventQueue();
    expect(h.queue, [
      for (final i in [0, 6, 7, 2, 3, 1, 4, 5, 8, 9]) ids[i],
    ]);

    await viewModel().playAt(state().upNext[1]);
    await pumpEventQueue();
    expect(h.player.state.currentIndex, 4);
    expect(h.player.state.currentSongId, ids[3]);
    expect(state().current?.id, ids[3]);
  });

  test('playAt while paused plays the song, as a tap in every other list does', () async {
    await start();
    await playWithTwoAdded();
    await h.player.pause();
    await pumpEventQueue();
    expect(h.player.state.isPlaying, isFalse);

    await viewModel().playAt(state().upNext[1]);
    await pumpEventQueue();
    expect(h.player.state.currentSongId, ids[2]);
    expect(h.player.state.isPlaying, isTrue);
  });

  test('remove goes through the host; its undo puts the song back', () async {
    await start();
    await playWithTwoAdded();
    h.host.calls.clear();

    final undo = await viewModel().remove(state().upNext[0]);
    await pumpEventQueue();
    expect(h.host.calls, ['removeAt(3)']);
    expect(h.queue, isNot(contains(ids[1])));
    expect(songIdsOf(state().upNext).first, ids[2]);

    await undo();
    await pumpEventQueue();
    expect(h.queue, [
      for (final i in [0, 6, 7, 1, 2, 3, 4, 5, 8, 9]) ids[i],
    ]);
    expect(songIdsOf(state().upNext).first, ids[1]);
  });

  test('playNext goes through the host and updates the groups', () async {
    await start();
    await playWithTwoAdded();
    h.host.calls.clear();

    await viewModel().playNext(state().upNext[2]);
    await pumpEventQueue();
    expect(h.host.calls, ['playNext(${ids[3]})']);
    expect(songIdsOf(state().addedByYou), [ids[3], ids[6], ids[7]]);
  });

  test('History holds the songs before this one, in queue order, and starts closed', () async {
    await start();
    await h.controller.playSongs(ids, listName: 'Rainy Day Mix', startIndex: 4);
    await pumpEventQueue();
    expect(state().historyCount, 4);
    expect(songIdsOf(state().history), [ids[0], ids[1], ids[2], ids[3]]);
    expect([for (final e in state().history) e.queueIndex], [0, 1, 2, 3]);
    expect(state().isHistoryOpen, isFalse);

    viewModel().toggleHistory();
    expect(state().isHistoryOpen, isTrue);

    // A tap on a History row plays that song again, from its place in the queue.
    await viewModel().playAt(state().history[1]);
    await pumpEventQueue();
    expect(h.player.state.currentSongId, ids[1]);
    expect(state().historyCount, 1);
    expect(songIdsOf(state().history), [ids[0]]);
  });

  test('History shows only the last page of songs, with the full count', () async {
    await start(pageSize: 3);
    await h.controller.playSongs(ids, listName: 'Rainy Day Mix', startIndex: 7);
    await pumpEventQueue();
    expect(state().historyCount, 7);
    expect(songIdsOf(state().history), [ids[4], ids[5], ids[6]]);
  });

  test('the first song has no history', () async {
    await start();
    await h.controller.playSongs(ids, listName: 'Rainy Day Mix');
    await pumpEventQueue();
    expect(state().historyCount, 0);
    expect(state().history, isEmpty);
  });

  test('Clear takes every Play next song out; one Undo puts them all back in place', () async {
    await start();
    await playWithTwoAdded();
    final commandsBefore = h.player.commandCount;

    final (count, undo) = await viewModel().clearAddedByYou();
    await pumpEventQueue();
    expect(count, 2);
    // One to read the queue and one to change it, however many songs go.
    expect(h.player.commandCount - commandsBefore, 2);
    expect(h.queue, [
      for (final i in [0, 1, 2, 3, 4, 5, 8, 9]) ids[i],
    ]);
    expect(state().addedByYou, isEmpty);
    expect(h.container.read(playerControllerProvider).addedByYouSongIds, isEmpty);

    await undo();
    await pumpEventQueue();
    expect(h.player.commandCount - commandsBefore, 4);
    expect(h.queue, [
      for (final i in [0, 6, 7, 1, 2, 3, 4, 5, 8, 9]) ids[i],
    ]);
    expect(songIdsOf(state().addedByYou), [ids[6], ids[7]]);
  });

  test('Undo of Clear puts the songs after the song that plays by then', () async {
    await start();
    await playWithTwoAdded();
    final (_, undo) = await viewModel().clearAddedByYou();
    await h.player.skipToNext();
    await undo();
    await pumpEventQueue();
    expect(h.queue, [
      for (final i in [0, 1, 6, 7, 2, 3, 4, 5, 8, 9]) ids[i],
    ]);
    expect(h.player.state.currentSongId, ids[1]);
    expect(songIdsOf(state().addedByYou), [ids[6], ids[7]]);
  });

  test('Undo of Clear leaves a queue alone that was started since', () async {
    await start();
    await playWithTwoAdded();
    final (_, undo) = await viewModel().clearAddedByYou();
    await h.controller.playSongs([ids[8], ids[9]], listName: 'Another list');
    await undo();
    expect(h.queue, [ids[8], ids[9]]);
    expect(h.container.read(playerControllerProvider).addedByYouSongIds, isEmpty);
  });

  test('songs added to the end carry the tag in Up next', () async {
    await start();
    await h.controller.playSongs(ids.sublist(0, 9), listName: 'Rainy Day Mix');
    await h.controller.playNext(ids[7]);
    await h.controller.addToEnd(ids[9]);
    await pumpEventQueue();
    expect(state().addedByYou.any((e) => e.hasAddedTag), isFalse);
    expect(
      [
        for (final e in state().upNext)
          if (e.hasAddedTag) e.song.id,
      ],
      [ids[9]],
    );
  });

  group('a song that the user added and the list has too: only the added copy is marked,', () {
    /// The songs after the current one, by seed position: "next" is in the "Added by you" group,
    /// "tag" has the tag in Up next.
    Future<List<String>> shown() async {
      await pumpEventQueue();
      return [
        for (final entry in state().addedByYou) '${ids.indexOf(entry.song.id)} next',
        for (final entry in state().upNext)
          '${ids.indexOf(entry.song.id)}${entry.hasAddedTag ? ' tag' : ''}',
      ];
    }

    Future<void> playList(List<int> seedPositions) =>
        h.controller.playSongs([for (final i in seedPositions) ids[i]], listName: 'Rainy Day Mix');

    QueueEntry upNextAt(int index) => state().upNext[index];

    setUp(() async {
      await start();
      await playList([0, 1, 2, 3]);
      await h.controller.addToEnd(ids[1]);
      await h.controller.addAllToEnd([ids[2]]);
    });
    const added = ['1', '2', '3', '1 tag', '2 tag'];

    test('and the undo of adding it once more leaves the first mark', () async {
      expect(await shown(), added);
      final (_, undo) = await h.controller.addToEnd(ids[1]);
      expect(await shown(), [...added, '1 tag']);
      await undo();
      expect(await shown(), added);
    });

    test('while the list copy plays and after it, until the added one plays', () async {
      await h.player.skipToNext();
      expect(await shown(), ['2', '3', '1 tag', '2 tag']);
      await h.player.skipToIndex(4);
      expect(await shown(), ['2 tag']);
      await h.player.skipToIndex(0);
      expect(await shown(), ['1', '2', '3', '1', '2 tag']);
    });

    test('after a drag past the list copy', () async {
      await shown();
      await viewModel().move(upNextAt(3), above: const [], below: [upNextAt(0)]);
      expect(await shown(), ['1 tag', '1', '2', '3', '2 tag']);
      await viewModel().move(upNextAt(1), above: [upNextAt(4)], below: const []);
      expect(await shown(), ['1 tag', '2', '3', '2 tag', '1']);
    });

    test('after either copy is removed, and after the undo', () async {
      await shown();
      final undoList = await viewModel().remove(upNextAt(0));
      expect(await shown(), ['2', '3', '1 tag', '2 tag']);
      await undoList();
      expect(await shown(), added);
      final undoAdded = await viewModel().remove(upNextAt(3));
      expect(await shown(), ['1', '2', '3', '2 tag']);
      await undoAdded();
      expect(await shown(), added);
    });

    test('with shuffle on (as many tags) and off again', () async {
      await h.controller.setShuffle(ShuffleKind.random);
      final shuffled = await shown();
      expect(shuffled, unorderedEquals(added));
      await h.controller.setShuffle(ShuffleKind.off);
      final tagged = [
        for (final row in await shown())
          if (row.endsWith('tag')) row,
      ];
      expect(tagged, unorderedEquals(['1 tag', '2 tag']));
      expect((await shown()).take(3), ['1', '2', '3']);
    });

    test('in the group of Play next, also when the list copy follows it', () async {
      await playList([0, 3, 1, 2, 1]);
      final undo = await h.controller.playNext(ids[1]);
      expect(await shown(), ['1 next', '3', '2', '1']);
      await undo();
      expect(await shown(), ['3', '1', '2', '1']);

      await playList([0, 1, 1, 2]);
      final undoAll = await h.controller.playAllNext([ids[4], ids[1]]);
      expect(await shown(), ['4 next', '1 next', '1', '2']);
      final (count, undoClear) = await viewModel().clearAddedByYou();
      expect(count, 2);
      expect(await shown(), ['1', '2']);
      await undoClear();
      expect(await shown(), ['4 next', '1 next', '1', '2']);
      await undoAll!();
      expect(await shown(), ['1', '1', '2']);

      await h.controller.playAllNext([ids[4], ids[1]]);
      await h.player.skipToIndex(2);
      expect(await shown(), ['1', '2'], reason: 'the added copy plays');
    });

    test('after a jump over the added copies', () async {
      await playList([0, 3, 1, 2]);
      await h.controller.playNext(ids[4]);
      await h.controller.playNext(ids[1]);
      expect(await shown(), ['1 next', '4 next', '3', '2']);
      await h.controller.addToEnd(ids[4]);
      await h.player.skipToIndex(4);
      expect(await shown(), ['4 tag']);
    });

    test('with songs added while the whole library is shuffled', () async {
      final shuffling = h.controller.playShuffled(
        ids,
        listName: 'Rainy Day Mix',
        kind: ShuffleKind.random,
      );
      final adding = h.controller.addToEnd(ids[5]);
      await Future.wait([shuffling, adding]);
      final rows = await shown();
      expect(rows.last, '5 tag');
      expect(rows.where((row) => row.endsWith('tag')), hasLength(1));
    });
  });
}
