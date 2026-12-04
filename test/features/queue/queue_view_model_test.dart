import 'package:flutter_test/flutter_test.dart';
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
  QueueViewModel viewModel() =>
      h.container.read(queueViewModelProvider.notifier);
  List<int> songIdsOf(List<QueueEntry> entries) => [
    for (final e in entries) e.song.id,
  ];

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
    expect(state().addedByYou.every((e) => e.isAddedByYou), isTrue);
    // Default page size 30: all 7 other songs show.
    expect(songIdsOf(state().upNext), [
      for (final i in [1, 2, 3, 4, 5, 8, 9]) ids[i],
    ]);
    expect(state().upNext.first.queueIndex, 3);
    expect(state().upNext.any((e) => e.isAddedByYou), isFalse);
    expect(state().hiddenUpNextCount, 0);
  });

  test(
    'Up next shows the tuned page size and Show more adds that many',
    () async {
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
    },
  );

  test('playAt and move go to the player', () async {
    await start();
    await playWithTwoAdded();

    await viewModel().move(state().upNext[0], 5);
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

  test(
    'playNext and smart shuffle go through the host and update the groups',
    () async {
      await start();
      await playWithTwoAdded();
      h.host.calls.clear();

      await viewModel().playNext(state().upNext[2]);
      await pumpEventQueue();
      expect(h.host.calls, ['playNext(${ids[3]})']);
      expect(songIdsOf(state().addedByYou), [ids[3], ids[6], ids[7]]);

      await viewModel().setShuffle(true);
      expect(h.host.calls.last, 'setShuffle(true)');
      expect(h.session.isShuffleOn, isTrue);
    },
  );
}
