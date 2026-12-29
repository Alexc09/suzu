import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/shuffle/shuffle_choice.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/player_bar/player_controller.dart';
import 'package:music_player/platform/models.dart';

import 'player_test_kit.dart';

void main() {
  late PlayerHarness h;
  late List<int> ids;

  setUp(() async {
    h = await PlayerHarness.start();
    ids = h.songIds;
  });
  tearDown(() => h.dispose());

  test('shuffle off puts each copy of a song at its own place in the list', () async {
    final [a, b, c, d, e, ...] = ids;
    final list = [a, b, c, a, d, e, b];
    await h.controller.playSongs(list, listName: 'Road trip');
    for (var round = 0; round < 5; round++) {
      await h.controller.setShuffle(ShuffleKind.random);
    }
    expect(h.queue, isNot(list));
    await h.controller.setShuffle(ShuffleKind.off);
    expect(h.queue, list);
  });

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

    test('a song that is in the list twice starts at the row tapped', () async {
      final [a, b, c, d, e, ...] = h.songIds;
      await h.controller.playSongs([a, b, c, a, d, e], listName: 'Road trip', startIndex: 3);
      expect(h.queue, [a, b, c, a, d, e]);
      expect(h.player.state.currentIndex, 3);
    });

    test('songs that are gone are left out and the start moves with them', () async {
      final [a, b, c, ...] = h.songIds;
      const gone = 9999;
      await h.controller.playSongs([gone, a, gone, b, c], listName: 'Road trip', startIndex: 3);
      expect(h.player.state.currentSongId, b);
      await h.controller.playSongs([a, b, gone], listName: 'Road trip', startIndex: 2);
      expect(h.player.state.currentSongId, b, reason: 'nothing comes after the song that is gone');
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
      'playShuffled plays from the first song of the shuffled order',
      () async {
        await h.controller.playShuffled(
          ids,
          listName: 'Rainy Day Mix',
          kind: ShuffleKind.random,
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
        expect(h.session.shuffleKind, ShuffleKind.random);
        expect(h.session.isWholeLibrary, isFalse);
        expect(
          h.session.listSongIds,
          ids,
          reason: 'the list order is kept to undo shuffle',
        );
      },
    );
  });

  group('playSongFrom', () {
    test('a song in the queue: its nearest copy plays from there, and the queue stays', () async {
      final [a, b, c, d, e, ...] = ids;
      final list = [b, a, c, d, a, e, b];
      for (final (current, copy) in [(0, 1), (3, 4), (6, 4), (1, 1)]) {
        await h.controller.playSongs(list, listName: 'Road trip', startIndex: current);
        await h.player.pause();
        await h.controller.playSongFrom(a, positionMs: 53000, listName: 'Whole library');
        expect(h.player.state.currentIndex, copy, reason: 'from song $current');
        expect(h.player.state.positionMs, 53000);
        expect(h.player.state.isPlaying, isTrue);
        expect(h.queue, list);
        expect(h.session.listName, 'Road trip');
      }
    });

    test('a song that is not in the queue plays from there, in the whole library', () async {
      final [a, b, c, ...] = ids;
      await h.controller.playSongs([a, b], listName: 'Road trip');
      await h.player.pause();
      await h.controller.playSongFrom(c, positionMs: 53000, listName: 'Whole library');
      expect(h.queue, unorderedEquals(ids));
      expect(h.player.state.currentSongId, c);
      expect(h.player.state.positionMs, 53000);
      expect(h.player.state.isPlaying, isTrue);
      expect(h.session.listName, 'Whole library');
    });
  });

  group('shuffle around the playing song', () {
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

    final head = [2, 6]; // Current, Added by you.
    final others = [0, 1, 3, 4, 5, 7];

    test(
      'on: the current song stays, all others come shuffled after the added run, no skips',
      () async {
        await playWithAddedSong();
        await h.controller.setShuffle(ShuffleKind.random);
        await pumpEventQueue();

        expect(h.player.state.currentIndex, 0);
        expect(h.player.state.currentSongId, ids[2]);
        expect(
          h.player.state.positionMs,
          1000,
          reason: 'the song keeps playing where it was',
        );
        expect(h.queue.sublist(0, 2), [for (final i in head) ids[i]]);
        final tail = h.queue.sublist(2);
        expect(tail.toSet(), {for (final i in others) ids[i]});
        expect(tail, hasLength(others.length));
        expect(
          tail,
          isNot([for (final i in others) ids[i]]),
          reason: 'seed 7 must reorder them',
        );
        expect(
          h.playEvents,
          isEmpty,
          reason: 'shuffle must not skip or restart the song',
        );
        expect(h.session.shuffleKind, ShuffleKind.random);
        expect(h.session.addedByYouSongIds, {ids[6]});
      },
    );

    test('off: the list order comes back and the added song stays', () async {
      await playWithAddedSong();
      await h.controller.setShuffle(ShuffleKind.random);
      await h.controller.setShuffle(ShuffleKind.off);
      await pumpEventQueue();

      expect(h.queue, [
        for (final i in [0, 1, ...head, 3, 4, 5, 7]) ids[i],
      ]);
      expect(h.player.state.currentIndex, 2);
      expect(h.session.shuffleKind, ShuffleKind.off);
      expect(h.session.addedByYouSongIds, {ids[6]});
      expect(h.playEvents, isEmpty);
    });
  });

  group('shuffle kinds', () {
    test(
      'Shuffle uses every song once and repeats for the same seed',
      () async {
        await h.controller.playShuffled(
          ids,
          listName: 'Rainy Day Mix',
          kind: ShuffleKind.random,
        );
        final first = [...h.queue];
        expect(first, unorderedEquals(ids));

        final again = await PlayerHarness.start(); // Same seed, same songs.
        addTearDown(again.dispose);
        await again.controller.playShuffled(
          again.songIds,
          listName: 'Rainy Day Mix',
          kind: ShuffleKind.random,
        );
        expect(again.queue, first);

        final other = await PlayerHarness.start(seed: 8);
        addTearDown(other.dispose);
        await other.controller.playShuffled(
          other.songIds,
          listName: 'Rainy Day Mix',
          kind: ShuffleKind.random,
        );
        expect(
          other.queue,
          isNot(first),
          reason: 'another seed, another order',
        );
      },
    );

    test(
      'Shuffle by similarity keeps each cluster together, untagged songs last',
      () async {
        final s = await PlayerHarness.start(
          songCount: 12,
          overrides: [
            tuningProvider.overrideWithValue(
              const Tuning(queue: QueueTuning(similarityShuffleTopCount: 1)),
            ),
          ],
        );
        addTearDown(s.dispose);
        await seedClusterEmbeddings(
          s,
          clusterCount: 3,
          untaggedIndexes: {4, 10},
        );
        await s.controller.playShuffled(
          s.songIds,
          listName: 'Rainy Day Mix',
          kind: ShuffleKind.similarity,
        );
        final queue = s.queue;
        expect(queue, unorderedEquals(s.songIds));
        expect(queue.sublist(10).toSet(), {
          s.songIds[4],
          s.songIds[10],
        }, reason: 'songs without AI tags go last');
        final clusters = clustersOf(s, queue.sublist(0, 10), 3);
        var changes = 0;
        for (var i = 1; i < clusters.length; i++) {
          if (clusters[i] != clusters[i - 1]) changes++;
        }
        expect(changes, 2, reason: 'each of the 3 clusters plays in one run');
        expect(s.session.shuffleKind, ShuffleKind.similarity);
      },
    );

    test(
      'Shuffle by similarity on the queue starts near the song that plays',
      () async {
        final s = await PlayerHarness.start(
          songCount: 12,
          overrides: [
            tuningProvider.overrideWithValue(
              const Tuning(queue: QueueTuning(similarityShuffleTopCount: 1)),
            ),
          ],
        );
        addTearDown(s.dispose);
        await seedClusterEmbeddings(s, clusterCount: 3);
        await s.controller.playSongs(
          s.songIds,
          listName: 'Rainy Day Mix',
          startIndex: 1,
        );
        await s.controller.setShuffle(ShuffleKind.similarity);
        expect(s.player.state.currentSongId, s.songIds[1]);
        expect(
          clustersOf(s, s.queue.sublist(1, 4), 3),
          [1, 1, 1],
          reason: 'the 3 other songs of the playing song\'s cluster come next',
        );
      },
    );
  });

  test('Shuffle by similarity does not repeat the playing song when it is queued again', () async {
    final s = await PlayerHarness.start(songCount: 12);
    addTearDown(s.dispose);
    await seedClusterEmbeddings(s, clusterCount: 3);
    final [playing, ...others] = s.songIds;
    final list = [playing, ...others.take(5), playing, ...others.skip(5)];
    await s.controller.playSongs(list, listName: 'Rainy Day Mix');
    for (var i = 0; i < 10; i++) {
      await s.controller.setShuffle(ShuffleKind.similarity);
      expect(s.queue, unorderedEquals(list));
      expect(s.queue[1], isNot(playing), reason: 'shuffle $i');
    }
  });

  group('Shuffle by similarity: the song that plays now comes back late or never', () {
    late PlayerHarness s;
    setUp(() async {
      s = await PlayerHarness.start(songCount: 24);
      await seedClusterEmbeddings(s, clusterCount: 3);
    });
    tearDown(() => s.dispose());

    /// How many songs after the playing one it comes again; null when it does not.
    int? comesBackAfter() {
      final state = s.player.state;
      final next = state.queueSongIds.indexOf(state.currentSongId!, state.currentIndex + 1);
      return next < 0 ? null : next - state.currentIndex;
    }

    test('in a list that has every song once it never does, wherever shuffle starts', () async {
      for (final start in [0, 11, 23]) {
        await s.controller.playSongs(s.songIds, listName: 'Rainy Day Mix', startIndex: start);
        await s.player.setRepeatMode(RepeatMode.all);
        for (final kind in [
          ShuffleKind.similarity,
          ShuffleKind.similarity,
          ShuffleKind.off,
          ShuffleKind.random,
          ShuffleKind.similarity,
        ]) {
          await s.controller.setShuffle(kind);
          expect(s.queue, unorderedEquals(s.songIds));
        }
        await s.controller.shuffleWholeLibrary(
          listName: 'Whole library',
          kind: ShuffleKind.similarity,
        );
        expect(comesBackAfter(), isNull);
        await s.controller.playShuffled(
          s.songIds,
          listName: 'Rainy Day Mix',
          kind: ShuffleKind.similarity,
        );
        expect(s.queue, unorderedEquals(s.songIds));
      }
    });

    test('a second copy in the list comes in the second half', () async {
      final list = [...s.songIds, s.songIds[4]];
      await s.controller.playSongs(list, listName: 'Rainy Day Mix', startIndex: 4);
      for (var i = 0; i < 10; i++) {
        await s.controller.setShuffle(ShuffleKind.similarity);
        expect(s.queue, unorderedEquals(list));
        expect(comesBackAfter(), greaterThanOrEqualTo(10));
      }
    });

    test('also behind songs added with Play next', () async {
      final list = [...s.songIds, s.songIds[4]];
      await s.controller.playSongs(list, listName: 'Rainy Day Mix', startIndex: 4);
      await s.controller.playNext(s.songIds[7]);
      for (var i = 0; i < 10; i++) {
        await s.controller.setShuffle(ShuffleKind.similarity);
        expect(s.queue, unorderedEquals(list));
        expect(comesBackAfter(), greaterThanOrEqualTo(10));
      }
    });
  });

  group('a shuffle change shows at once, before the queue is reordered', () {
    late HeldQueuePlayer player;
    late PlayerHarness held;

    setUp(() async {
      held = await PlayerHarness.start(
        player: (timers) => player = HeldQueuePlayer(periodicTimer: timers),
      );
      await held.controller.playSongs(held.songIds, listName: 'Rainy Day Mix');
    });
    tearDown(() => held.dispose());

    test('the session has the new kind while the reorder still waits', () async {
      player.hold = Completer<void>();
      final reorder = held.controller.setShuffle(ShuffleKind.random);
      await pumpEventQueue();
      expect(held.session.shuffleKind, ShuffleKind.random);
      expect(held.queue, held.songIds, reason: 'the queue is not reordered yet');

      player.hold!.complete();
      await reorder;
      expect(held.queue, isNot(held.songIds));
      expect(held.queue.toSet(), held.songIds.toSet());
    });

    test('a failed reorder puts the kind before back', () async {
      player.failure = StateError('The player is gone');
      await expectLater(held.controller.setShuffle(ShuffleKind.random), throwsStateError);
      expect(held.session.shuffleKind, ShuffleKind.off);
      expect(held.queue, held.songIds);
    });

    test('quick changes reorder one at a time; a replaced one is skipped', () async {
      player.hold = Completer<void>();
      final first = held.controller.setShuffle(ShuffleKind.random);
      await pumpEventQueue();
      final second = held.controller.setShuffle(ShuffleKind.off);
      final third = held.controller.setShuffle(ShuffleKind.random);
      expect(held.session.shuffleKind, ShuffleKind.random);
      player.hold!.complete();
      await Future.wait([first, second, third]);
      // The first and the third reorder; "off" was replaced before its turn.
      expect(player.replaceCount, 2);
      expect(held.session.shuffleKind, ShuffleKind.random);
      expect(held.queue.toSet(), held.songIds.toSet());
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

    test('Play next moves only the nearest copy of a song; undo brings back the queue', () async {
      final [a, b, c, d, ...] = ids;
      final list = [b, a, c, b, d, b, c];
      await h.controller.playSongs(list, listName: 'Road trip', startIndex: 1);
      for (final playNext in [
        () => h.controller.playNext(b),
        () async => (await h.controller.playAllNext([b]))!,
      ]) {
        final undo = await playNext();
        expect(h.queue, [b, a, b, c, d, b, c]);
        await undo();
        expect(h.queue, list);
      }

      final undo = await h.controller.playAllNext([c, ids[6], b]);
      expect(h.queue, [b, a, c, ids[6], b, d, b, c]);
      await undo!();
      expect(h.queue, list);
      expect(h.session.addedByYouSongIds, isEmpty);
    });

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

  group('added to the end of the queue (the "Added by you" tag)', () {
    test('addToEnd marks the song; its undo takes the mark away', () async {
      await h.controller.playSongs(
        ids.sublist(0, 4),
        listName: 'Rainy Day Mix',
      );
      final (_, undo) = await h.controller.addToEnd(ids[6]);
      expect(h.session.addedToEndSongIds, {ids[6]});

      await undo();
      expect(h.session.addedToEndSongIds, isEmpty);
    });

    test(
      'addAllToEnd marks every added song; its undo takes the marks away',
      () async {
        await h.controller.playSongs(
          ids.sublist(0, 4),
          listName: 'Rainy Day Mix',
        );
        final undo = await h.controller.addAllToEnd([ids[5], ids[6]]);
        expect(h.session.addedToEndSongIds, {ids[5], ids[6]});
        expect(h.session.addedByYouSongIds, isEmpty);

        await undo!();
        expect(h.session.addedToEndSongIds, isEmpty);
      },
    );

    test(
      'removing a marked song drops its mark; undo brings it back',
      () async {
        await h.controller.playSongs(
          ids.sublist(0, 4),
          listName: 'Rainy Day Mix',
        );
        await h.controller.addToEnd(ids[6]);

        final undo = await h.controller.removeAt(4);
        expect(h.session.addedToEndSongIds, isEmpty);

        await undo();
        expect(h.session.addedToEndSongIds, {ids[6]});
      },
    );

    test('playing a new list clears the marks', () async {
      await h.controller.playSongs(
        ids.sublist(0, 4),
        listName: 'Rainy Day Mix',
      );
      await h.controller.addToEnd(ids[6]);

      await h.controller.playSongs(ids.sublist(0, 2), listName: 'Night Drive');
      expect(h.session.addedToEndSongIds, isEmpty);
    });

    test('a song that starts playing loses its mark', () async {
      await h.controller.playSongs(
        ids.sublist(0, 2),
        listName: 'Rainy Day Mix',
      );
      await h.controller.addToEnd(ids[6]);
      await h.controller.addToEnd(ids[7]);

      await h.player.skipToNext();
      await h.player.skipToNext();
      await pumpEventQueue();
      expect(h.player.state.currentSongId, ids[6]);
      expect(h.session.addedToEndSongIds, {ids[7]});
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
        await h.controller.shuffleWholeLibrary(
          listName: 'Whole library',
          kind: ShuffleKind.random,
        );
        expect(h.queue.first, ids[3]);
        expect(h.queue.toSet(), ids.toSet());
        expect(h.queue.length, ids.length);
        expect(h.player.state.currentSongId, ids[3]);
        expect(h.session.shuffleKind, ShuffleKind.random);
        expect(h.session.isWholeLibrary, isTrue);
        expect(h.session.listName, 'Whole library');
      },
    );

    test(
      'turning shuffle off afterwards puts the library in its own (title) order',
      () async {
        await h.controller.playSongs([ids[3]], listName: 'Rainy Day Mix');
        await h.controller.shuffleWholeLibrary(
          listName: 'Whole library',
          kind: ShuffleKind.random,
        );
        await h.controller.setShuffle(ShuffleKind.off);
        // The library's own order is by title.
        final byTitle = [
          for (final song in await h.db.songQueries.watchPresentSongs().first)
            song.id,
        ];
        expect(h.queue, byTitle);
        expect(h.player.state.currentSongId, ids[3]);
      },
    );

    test('with nothing playing, plays the whole library shuffled', () async {
      await h.controller.shuffleWholeLibrary(
        listName: 'Whole library',
        kind: ShuffleKind.random,
      );
      expect(h.queue.toSet(), ids.toSet());
      expect(h.session.isShuffleOn, isTrue);
      expect(h.session.listName, 'Whole library');
    });
  });

  // Each queue command reaches the phone's media notification, so a loop of one command per
  // song flooded it (~650 songs). These edits must cost the same few calls at any queue size.
  group('a 600-song queue is edited with a fixed number of calls', () {
    late PlayerHarness big;

    setUp(() async {
      big = await PlayerHarness.start(songCount: 600);
      await seedClusterEmbeddings(big, clusterCount: 3);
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

    for (final kind in [ShuffleKind.random, ShuffleKind.similarity]) {
      test('$kind on and off', () async {
        final current = big.player.state.currentSongId;
        // Reads the state, checks it again before the change, then one replace.
        expect(await commandsFor(() => big.controller.setShuffle(kind)), 3);
        expect(big.queue.toSet(), big.songIds.toSet());
        expect(big.queue, isNot(big.songIds));
        expect(
          await commandsFor(() => big.controller.setShuffle(ShuffleKind.off)),
          2, // Nothing to work out: reads the state once.
        );
        expect(big.queue, big.songIds);
        expect(big.player.state.currentSongId, current);
        expect(big.player.state.currentIndex, 1);
      });

      test('$kind of a new list', () async {
        expect(
          await commandsFor(
            () => big.controller.playShuffled(
              big.songIds,
              listName: 'Rainy Day Mix',
              kind: kind,
            ),
          ),
          1, // One setQueue.
        );
        expect(big.queue.toSet(), big.songIds.toSet());
      });

      test('$kind of the whole library', () async {
        final current = big.player.state.currentSongId;
        expect(
          await commandsFor(
            () => big.controller.shuffleWholeLibrary(
              listName: 'Whole library',
              kind: kind,
            ),
          ),
          3, // Reads the state twice, then one replace.
        );
        expect(big.queue.first, big.songIds.first, reason: 'history stays');
        expect(big.player.state.currentSongId, current);
        expect(big.queue.toSet(), big.songIds.toSet());
        expect(big.session.listName, 'Whole library');
      });
    }

    test('play many songs next', () async {
      final picks = big.songIds.reversed.take(50).toList();
      expect(await commandsFor(() => big.controller.playAllNext(picks)), 2);
      expect(big.queue.sublist(2, 52), picks);
      expect(big.queue, hasLength(600));
    });
  });
}

