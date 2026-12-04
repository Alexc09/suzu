import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/player_bar/player_controller.dart';

import 'player_test_kit.dart';

void main() {
  late PlayerHarness h;
  late List<int> ids;

  setUp(() async {
    h = await PlayerHarness.start();
    ids = h.songIds;
  });
  tearDown(() => h.dispose());

  group('playSongs', () {
    test(
      'queues the list in order, starts at the start index and names the list',
      () async {
        await h.controller.playSongs(
          ids,
          listName: 'Rainy Day Mix',
          startIndex: 2,
        );
        expect(h.queue, ids);
        expect(h.player.state.currentIndex, 2);
        expect(h.player.state.currentSongId, ids[2]);
        expect(h.player.state.isPlaying, isTrue);
        expect(h.session.listName, 'Rainy Day Mix');
        expect(h.session.listSongIds, ids);
        expect(h.session.isShuffleOn, isFalse);
      },
    );

    test('an empty list throws and leaves the queue alone', () async {
      await h.controller.playSongs(
        ids.sublist(0, 3),
        listName: 'Rainy Day Mix',
      );
      await expectLater(
        h.controller.playSongs(const [], listName: 'Nothing'),
        throwsA(isA<ArgumentError>()),
      );
      expect(h.queue, ids.sublist(0, 3));
      expect(h.session.listName, 'Rainy Day Mix');
    });

    test('playing a new list clears the Added by you marks', () async {
      await h.controller.playSongs(
        ids.sublist(0, 4),
        listName: 'Rainy Day Mix',
      );
      await h.controller.playNext(ids[3]);
      expect(h.session.addedByYouSongIds, {ids[3]});
      await h.controller.playSongs(ids.sublist(4), listName: 'Night Drive');
      expect(h.session.addedByYouSongIds, isEmpty);
      expect(h.session.listName, 'Night Drive');
    });

    test(
      'with shuffle, plays from the first song of the shuffled order',
      () async {
        await h.controller.playSongs(
          ids,
          listName: 'Rainy Day Mix',
          startIndex: 3,
          shuffle: true,
        );
        expect(h.player.state.currentIndex, 0);
        expect(h.player.state.currentSongId, h.queue.first);
        expect(h.queue.toSet(), ids.toSet());
        expect(h.queue, hasLength(ids.length));
        expect(
          h.queue,
          isNot(ids),
          reason: 'seed 7 must give a different order',
        );
        expect(h.session.isShuffleOn, isTrue);
        expect(
          h.session.listSongIds,
          ids,
          reason: 'the list order is kept to undo shuffle',
        );
      },
    );
  });

  group('smart shuffle', () {
    // Plays song 3 of 8 with song 7 moved up as "Added by you", 1 s into song 3.
    Future<void> playWithAddedSong() async {
      await h.controller.playSongs(
        ids,
        listName: 'Rainy Day Mix',
        startIndex: 2,
      );
      await h.controller.playNext(ids[6]);
      h.timers.fire(2); // 1 s played: a skip now would be reported.
      await pumpEventQueue();
      h.playEvents.clear();
    }

    final head = [0, 1, 2, 6]; // Played, current, Added by you.
    final rest = [3, 4, 5, 7];

    test(
      'on: the current song stays, only songs after the added run are reordered, no skips',
      () async {
        await playWithAddedSong();
        await h.controller.setShuffle(true);
        await pumpEventQueue();

        expect(h.player.state.currentIndex, 2);
        expect(h.player.state.currentSongId, ids[2]);
        expect(
          h.player.state.positionMs,
          1000,
          reason: 'the song keeps playing where it was',
        );
        expect(h.queue.sublist(0, 4), [for (final i in head) ids[i]]);
        final tail = h.queue.sublist(4);
        expect(tail.toSet(), {for (final i in rest) ids[i]});
        expect(tail, hasLength(rest.length));
        expect(
          tail,
          isNot([for (final i in rest) ids[i]]),
          reason: 'seed 7 must reorder them',
        );
        expect(
          h.playEvents,
          isEmpty,
          reason: 'shuffle must not skip or restart the song',
        );
        expect(h.session.isShuffleOn, isTrue);
        expect(h.session.addedByYouSongIds, {ids[6]});
      },
    );

    test('off: the list order comes back and the added song stays', () async {
      await playWithAddedSong();
      await h.controller.setShuffle(true);
      await h.controller.setShuffle(false);
      await pumpEventQueue();

      expect(h.queue, [
        for (final i in [...head, ...rest]) ids[i],
      ]);
      expect(h.player.state.currentIndex, 2);
      expect(h.session.isShuffleOn, isFalse);
      expect(h.session.addedByYouSongIds, {ids[6]});
      expect(h.playEvents, isEmpty);
    });
  });

  group('playNext', () {
    test(
      'moves a queued song right after the current one, marked; undo moves it back',
      () async {
        await h.controller.playSongs(ids, listName: 'Rainy Day Mix');
        final undo = await h.controller.playNext(ids[5]);
        expect(h.queue, [
          ids[0],
          ids[5],
          ids[1],
          ids[2],
          ids[3],
          ids[4],
          ids[6],
          ids[7],
        ]);
        expect(h.session.addedByYouSongIds, {ids[5]});

        await undo();
        expect(h.queue, ids);
        expect(h.session.addedByYouSongIds, isEmpty);
      },
    );

    test('inserts a song from outside the queue; undo removes it', () async {
      await h.controller.playSongs(
        ids.sublist(0, 4),
        listName: 'Rainy Day Mix',
        startIndex: 1,
      );
      final undo = await h.controller.playNext(ids[6]);
      expect(h.queue, [ids[0], ids[1], ids[6], ids[2], ids[3]]);
      expect(h.session.addedByYouSongIds, {ids[6]});

      await undo();
      expect(h.queue, ids.sublist(0, 4));
      expect(h.session.addedByYouSongIds, isEmpty);
    });

    test('the song playing now throws SongIsPlayingException', () async {
      await h.controller.playSongs(
        ids,
        listName: 'Rainy Day Mix',
        startIndex: 1,
      );
      await expectLater(
        h.controller.playNext(ids[1]),
        throwsA(isA<SongIsPlayingException>()),
      );
      expect(h.queue, ids);
      expect(h.session.addedByYouSongIds, isEmpty);
    });

    test(
      'playAllNext puts the songs after the current one in the given order',
      () async {
        await h.controller.playSongs(
          ids.sublist(0, 4),
          listName: 'Rainy Day Mix',
        );
        await h.controller.playAllNext([ids[6], ids[0], ids[3], ids[7]]);
        // The current song (ids[0]) is skipped; ids[3] moves up from the end.
        expect(h.queue, [ids[0], ids[6], ids[3], ids[7], ids[1], ids[2]]);
        expect(h.session.addedByYouSongIds, {ids[6], ids[3], ids[7]});
      },
    );

    test('a song that starts playing leaves the Added by you group', () async {
      await h.controller.playSongs(ids, listName: 'Rainy Day Mix');
      await h.controller.playNext(ids[5]);
      await h.controller.playNext(ids[6]);
      expect(h.session.addedByYouSongIds, {ids[5], ids[6]});

      await h.player.skipToNext();
      await pumpEventQueue();
      expect(h.player.state.currentSongId, ids[6]);
      expect(h.session.addedByYouSongIds, {ids[5]});
    });
  });

  group('addToEnd', () {
    test(
      'puts the song last, returns its 1-based place; undo removes it',
      () async {
        await h.controller.playSongs(
          ids.sublist(0, 4),
          listName: 'Rainy Day Mix',
        );
        final (place, undo) = await h.controller.addToEnd(ids[6]);
        expect(place, 5);
        expect(h.queue, [...ids.sublist(0, 4), ids[6]]);
        expect(
          h.session.addedByYouSongIds,
          isEmpty,
          reason: 'only Play next marks songs',
        );

        await undo();
        expect(h.queue, ids.sublist(0, 4));
      },
    );

    test('the song playing now throws SongIsPlayingException', () async {
      await h.controller.playSongs(
        ids.sublist(0, 4),
        listName: 'Rainy Day Mix',
      );
      await expectLater(
        h.controller.addToEnd(ids[0]),
        throwsA(isA<SongIsPlayingException>()),
      );
      expect(h.queue, ids.sublist(0, 4));
    });
  });

  group('removeAt', () {
    test('removes a later song; undo puts it back at the same place', () async {
      await h.controller.playSongs(
        ids,
        listName: 'Rainy Day Mix',
        startIndex: 2,
      );
      final undo = await h.controller.removeAt(4);
      expect(h.queue, [...ids.sublist(0, 4), ...ids.sublist(5)]);

      await undo();
      expect(h.queue, ids);
      expect(h.player.state.currentIndex, 2);
    });

    test(
      'removes an earlier song; undo restores it and the current song stays',
      () async {
        await h.controller.playSongs(
          ids,
          listName: 'Rainy Day Mix',
          startIndex: 2,
        );
        final undo = await h.controller.removeAt(0);
        expect(h.queue, ids.sublist(1));
        expect(h.player.state.currentSongId, ids[2]);

        await undo();
        expect(h.queue, ids);
        expect(h.player.state.currentIndex, 2);
        expect(h.player.state.currentSongId, ids[2]);
      },
    );

    test(
      'removing an added song drops its "Added by you" mark; undo brings it back',
      () async {
        await h.controller.playSongs(ids, listName: 'Rainy Day Mix');
        await h.controller.playNext(ids[5]);
        expect(h.session.addedByYouSongIds, {ids[5]});

        final undo = await h.controller.removeAt(1);
        expect(h.queue, isNot(contains(ids[5])));
        expect(h.session.addedByYouSongIds, isEmpty);

        await undo();
        expect(h.queue[1], ids[5]);
        expect(h.session.addedByYouSongIds, {ids[5]});
      },
    );

    test('the current index throws SongIsPlayingException', () async {
      await h.controller.playSongs(
        ids,
        listName: 'Rainy Day Mix',
        startIndex: 2,
      );
      await expectLater(
        h.controller.removeAt(2),
        throwsA(isA<SongIsPlayingException>()),
      );
      expect(h.queue, ids);
    });
  });

  group('shuffleWholeLibrary', () {
    test(
      'queues every other library song after the current one, shuffled, and turns shuffle on',
      () async {
        await h.controller.playSongs([ids[3]], listName: 'Rainy Day Mix');
        await h.controller.shuffleWholeLibrary(listName: 'Library');
        expect(h.queue.first, ids[3]);
        expect(h.queue.toSet(), ids.toSet());
        expect(h.queue.length, ids.length);
        expect(h.player.state.currentSongId, ids[3]);
        expect(h.session.isShuffleOn, isTrue);
        expect(h.session.listName, 'Library');
      },
    );

    test('with nothing playing, plays the whole library shuffled', () async {
      await h.controller.shuffleWholeLibrary(listName: 'Library');
      expect(h.queue.toSet(), ids.toSet());
      expect(h.session.isShuffleOn, isTrue);
    });
  });

  // Each queue command reaches the phone's media notification, so a loop of one command per
  // song flooded it (~650 songs). These edits must cost the same few calls at any queue size.
  group('a 600-song queue is edited with a fixed number of calls', () {
    late PlayerHarness big;

    setUp(() async {
      big = await PlayerHarness.start(songCount: 600);
      await big.controller.playSongs(
        big.songIds,
        listName: 'Rainy Day Mix',
        startIndex: 1,
      );
    });
    tearDown(() => big.dispose());

    Future<int> commandsFor(Future<void> Function() edit) async {
      final before = big.player.commandCount;
      await edit();
      return big.player.commandCount - before;
    }

    test('smart shuffle on and off', () async {
      final current = big.player.state.currentSongId;
      expect(await commandsFor(() => big.controller.setShuffle(true)), 2);
      expect(big.queue.toSet(), big.songIds.toSet());
      expect(big.queue, isNot(big.songIds));
      expect(await commandsFor(() => big.controller.setShuffle(false)), 2);
      expect(big.queue, big.songIds);
      expect(big.player.state.currentSongId, current);
      expect(big.player.state.currentIndex, 1);
    });

    test('shuffle the whole library', () async {
      final current = big.player.state.currentSongId;
      expect(
        await commandsFor(
          () => big.controller.shuffleWholeLibrary(listName: 'Library'),
        ),
        2, // Reads the state, then one replace.
      );
      expect(big.queue.first, big.songIds.first, reason: 'history stays');
      expect(big.player.state.currentSongId, current);
      expect(big.queue.toSet(), big.songIds.toSet());
      expect(big.session.listName, 'Library');
    });

    test('play many songs next', () async {
      final picks = big.songIds.reversed.take(50).toList();
      expect(await commandsFor(() => big.controller.playAllNext(picks)), 2);
      expect(big.queue.sublist(2, 52), picks);
      expect(big.queue, hasLength(600));
    });
  });
}
