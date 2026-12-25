import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/shuffle/shuffle_choice.dart';
import 'package:music_player/data/logic/similarity.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/sound_repository.dart';

import 'package:music_player/features/player_bar/player_controller.dart';
import 'package:music_player/platform/models.dart';

import 'player_test_kit.dart';

/// Runs [meanwhile] each time an order is being worked out, before it is ready.
class _BusySoundRepository extends SoundRepository {
  _BusySoundRepository(super.db, super.clock, super.tuning);

  Future<void> Function()? meanwhile;
  int workCount = 0;

  @override
  Future<EmbeddingMatrix> embeddingMatrix() async {
    workCount++;
    await meanwhile?.call();
    return super.embeddingMatrix();
  }
}

/// What the user and the player do while "Shuffle by similarity" is being worked out.
void main() {
  late PlayerHarness h;
  late HeldQueuePlayer player;
  late _BusySoundRepository sound;
  late List<int> ids;
  late List<int> listA;
  late List<int> listB;

  setUp(() async {
    h = await PlayerHarness.start(
      songCount: 30,
      player: (timers) => player = HeldQueuePlayer(periodicTimer: timers),
      overrides: [
        soundRepositoryProvider.overrideWith(
          (ref) => sound = _BusySoundRepository(
            ref.watch(databaseProvider),
            ref.watch(clockProvider),
            ref.watch(tuningProvider),
          ),
        ),
      ],
    );
    h.container.read(soundRepositoryProvider);
    await seedClusterEmbeddings(h, clusterCount: 3);
    ids = h.songIds;
    listA = ids.sublist(0, 15);
    listB = ids.sublist(20);
    await h.controller.playSongs(listA, listName: 'Rainy Day Mix');
  });
  tearDown(() => h.dispose());

  /// Does [action] once, during the first work.
  void duringTheFirst(Future<void> Function() action) {
    sound.meanwhile = () async {
      sound.meanwhile = null;
      await action();
      await pumpEventQueue();
    };
  }

  /// Play next with song 25 and Add to end of queue with song 26.
  Future<void> addSongs() async {
    await h.controller.playNext(ids[25]);
    await h.controller.addToEnd(ids[26]);
  }

  group('turning shuffle on', () {
    test('songs added meanwhile stay, the one to play next is next', () async {
      duringTheFirst(addSongs);
      await h.controller.setShuffle(ShuffleKind.similarity);
      expect(h.queue, unorderedEquals([...listA, ids[25], ids[26]]));
      expect(h.queue.take(2), [listA.first, ids[25]]);
      expect(h.session.addedByYouSongIds, {ids[25]});
      expect(h.session.shuffleKind, ShuffleKind.similarity);
      expect(h.queue.sublist(2), isNot([...listA.skip(1), ids[26]]));
      expect(sound.workCount, 2);
    });

    test('the next song starts meanwhile: all others follow the one that plays now', () async {
      duringTheFirst(() async {
        await h.player.skipToNext();
        await h.player.skipToNext();
      });
      await h.controller.setShuffle(ShuffleKind.similarity);
      expect(h.player.state.currentIndex, 0);
      expect(h.player.state.currentSongId, listA[2]);
      expect(h.queue, unorderedEquals(listA));
      expect(h.queue, isNot(listA));
      expect(h.session.shuffleKind, ShuffleKind.similarity);
    });

    test('another list started meanwhile plays as it is, with shuffle off', () async {
      duringTheFirst(() => h.controller.playSongs(listB, listName: 'Night Drive'));
      expect(await h.controller.setShuffle(ShuffleKind.similarity), isFalse);
      expect(h.queue, listB);
      expect(h.session.listName, 'Night Drive');
      expect(h.session.shuffleKind, ShuffleKind.off);
    });

    test('shuffle turned on for the other list too shuffles that one', () async {
      late Future<void> second;
      duringTheFirst(() async {
        await h.controller.playSongs(listB, listName: 'Night Drive');
        second = h.controller.setShuffle(ShuffleKind.random);
      });
      await h.controller.setShuffle(ShuffleKind.similarity);
      await second;
      expect(h.queue, unorderedEquals(listB));
      expect(h.queue, isNot(listB));
      expect(h.session.shuffleKind, ShuffleKind.random);
    });

    test('a song that starts at every attempt does not keep it going', () async {
      sound.meanwhile = () async {
        await h.player.skipToNext();
        await pumpEventQueue();
      };
      await h.controller.setShuffle(ShuffleKind.similarity);
      expect(sound.workCount, 3);
      expect(h.player.state.currentIndex, 0);
      expect(h.player.state.currentSongId, listA[3]);
      expect(h.queue, unorderedEquals(listA));
      expect(h.queue, isNot(listA));
      expect(h.session.shuffleKind, ShuffleKind.similarity);
    });

    test('turned off again meanwhile, the queue keeps the order of the list', () async {
      late Future<void> off;
      duringTheFirst(() async {
        off = h.controller.setShuffle(ShuffleKind.off);
      });
      await h.controller.setShuffle(ShuffleKind.similarity);
      await off;
      expect(h.queue, listA);
      expect(h.session.shuffleKind, ShuffleKind.off);
    });

    test('when the change that replaced it fails, the kind is the one of the queue', () async {
      late Future<void> second;
      duringTheFirst(() async {
        player.failure = StateError('The player is gone');
        second = h.controller.setShuffle(ShuffleKind.random);
        second.ignore();
      });
      await h.controller.setShuffle(ShuffleKind.similarity);
      await expectLater(second, throwsStateError);
      expect(h.queue, listA);
      expect(h.session.shuffleKind, ShuffleKind.off);
    });
  });

  group('another list that fails to start meanwhile', () {
    setUp(() => player.setQueueFailure = StateError('The player is gone'));

    test('shuffle shows off again, as the queue is', () async {
      duringTheFirst(
        () => expectLater(h.controller.playSongs(listB, listName: 'Night Drive'), throwsStateError),
      );
      expect(await h.controller.setShuffle(ShuffleKind.similarity), isFalse);
      expect(h.queue, listA);
      expect(h.session.listName, 'Rainy Day Mix');
      expect(h.session.shuffleKind, ShuffleKind.off);
    });

    test('shuffle shows off again when the list was to play shuffled', () async {
      duringTheFirst(
        () => expectLater(
          h.controller.playShuffled(listB, listName: 'Night Drive', kind: ShuffleKind.random),
          throwsStateError,
        ),
      );
      await h.controller.setShuffle(ShuffleKind.similarity);
      expect(h.queue, listA);
      expect(h.session.shuffleKind, ShuffleKind.off);
    });

    test('shuffle shows off again when the whole library was to play', () async {
      player.failure = StateError('The player is gone');
      duringTheFirst(
        () => expectLater(
          h.controller.shuffleWholeLibrary(listName: 'Whole library', kind: ShuffleKind.random),
          throwsStateError,
        ),
      );
      await h.controller.setShuffle(ShuffleKind.similarity);
      expect(h.queue, listA);
      expect(h.session.shuffleKind, ShuffleKind.off);
    });

    test('a shuffled queue that was to be put in order still shows shuffled', () async {
      await h.controller.setShuffle(ShuffleKind.random);
      final shuffled = [...h.queue];
      duringTheFirst(
        () => expectLater(h.controller.playSongs(listB, listName: 'Night Drive'), throwsStateError),
      );
      await h.controller.setShuffle(ShuffleKind.similarity);
      expect(h.queue, shuffled);
      expect(h.session.shuffleKind, ShuffleKind.random);
    });
  });

  group('the session of the last run comes back meanwhile', () {
    /// The app opens again on a queue with song 16 as Play next and song 17 added to the end.
    Future<void> restart() async {
      await h.controller.playNext(ids[16]);
      await h.controller.addToEnd(ids[17]);
      await pumpEventQueue();
      h.container.invalidate(playerControllerProvider);
      expect(h.session.listName, isNull, reason: 'it is not back yet');
    }

    test('a list played shuffled has only its own songs', () async {
      await restart();
      duringTheFirst(() async {
        await pumpEventQueue();
        expect(h.session.addedByYouSongIds, {ids[16]}, reason: 'it came back during the wait');
      });
      await h.controller.playShuffled(listB, listName: 'Night Drive', kind: ShuffleKind.similarity);
      expect(h.queue, unorderedEquals(listB));
      expect(h.session.addedByYouSongIds, isEmpty);
      expect(h.session.addedToEndSongIds, isEmpty);
    });

    test('what the user adds then comes along, and only that', () async {
      await restart();
      duringTheFirst(() async {
        await pumpEventQueue();
        await h.controller.playNext(ids[3]);
        await h.controller.addToEnd(ids[17]);
      });
      await h.controller.playShuffled(listB, listName: 'Night Drive', kind: ShuffleKind.similarity);
      expect(h.queue, unorderedEquals([...listB, ids[3], ids[17]]));
      expect(h.queue[1], ids[3]);
      expect(h.queue.last, ids[17]);
    });

    test('the whole library has each song once', () async {
      await restart();
      duringTheFirst(pumpEventQueue);
      await h.controller.shuffleWholeLibrary(
        listName: 'Whole library',
        kind: ShuffleKind.similarity,
      );
      expect(h.queue, unorderedEquals(ids));
      expect(h.session.addedByYouSongIds, isEmpty);
      expect(h.session.addedToEndSongIds, isEmpty);
    });

    test('Play next before the saved queue is back goes into that queue, with its mark', () async {
      final saved = player.queue;
      await pumpEventQueue();
      await player.setQueue(const []);
      player
        ..savedQueue = (items: saved, index: 2, positionMs: 0, repeatMode: RepeatMode.off)
        ..restoreHold = Completer<void>();
      h.container.invalidate(playerControllerProvider);
      final adding = h.controller.playNext(ids[18]);
      await pumpEventQueue();
      player.restoreHold!.complete();
      await adding;
      await pumpEventQueue();
      expect(h.queue, [...listA.take(3), ids[18], ...listA.skip(3)]);
      expect(h.session.listName, 'Rainy Day Mix');
      expect(h.session.addedByYouSongIds, {ids[18]});
    });

    test('it does not take the place of a list that is just starting', () async {
      player.getStateHold = Completer<void>();
      h.container.invalidate(playerControllerProvider);
      final names = <String?>[];
      final sessions = h.container.listen(
        playerControllerProvider,
        (_, session) => names.add(session.listName),
      );
      addTearDown(sessions.close);
      await pumpEventQueue();
      player.setQueueHold = Completer<void>();
      final start = h.controller.playSongs(listA, listName: 'Night Drive');
      await pumpEventQueue();
      expect(h.queue, listA, reason: 'the player has the list, the answer is on its way');
      player.getStateHold!.complete();
      await pumpEventQueue();
      player.setQueueHold!.complete();
      await start;
      await pumpEventQueue();
      expect(names, ['Night Drive']);
    });
  });

  group('playing a list shuffled', () {
    Future<bool> playListBShuffled() =>
        h.controller.playShuffled(listB, listName: 'Night Drive', kind: ShuffleKind.similarity);

    test('songs added meanwhile come along', () async {
      duringTheFirst(() async {
        await h.controller.playNext(ids[3]);
        await addSongs();
      });
      expect(await playListBShuffled(), isTrue);
      // Songs 25 and 26 are in the list too: Play next moves, Add to end adds, as always.
      expect(h.queue, unorderedEquals([...listB, ids[3], ids[26]]));
      expect(h.queue.last, ids[26]);
      final next = h.queue.sublist(1, 3);
      expect(next, h.queue.first == ids[25] ? contains(ids[3]) : [ids[25], ids[3]]);
      expect(h.session.addedByYouSongIds, containsAll([ids[3]]));
      expect(h.session.addedToEndSongIds, {ids[26]});
      expect(h.session.shuffleKind, ShuffleKind.similarity);
    });

    test('a song added while the songs of the list are read comes along', () async {
      await pumpEventQueue();
      // Holds back every other read.
      final reading = Completer<void>();
      final busy = h.db.transaction(() => reading.future);
      final playing = playListBShuffled();
      await h.controller.playNext(ids[3]);
      reading.complete();
      await busy;
      await playing;
      expect(h.queue, unorderedEquals([...listB, ids[3]]));
      expect(h.session.addedByYouSongIds, {ids[3]});
    });

    test('songs added before belong to the list before', () async {
      await addSongs();
      await h.controller.playShuffled(
        ids.sublist(15, 20),
        listName: 'Night Drive',
        kind: ShuffleKind.similarity,
      );
      expect(h.queue, unorderedEquals(ids.sublist(15, 20)));
      expect(h.session.addedByYouSongIds, isEmpty);
    });

    test('a song that was added before and is added again comes along', () async {
      await h.controller.playNext(ids[16]);
      await h.controller.addToEnd(ids[17]);
      duringTheFirst(() async {
        await h.controller.playNext(ids[16]);
        await h.controller.addToEnd(ids[17]);
      });
      await playListBShuffled();
      expect(h.queue, unorderedEquals([...listB, ids[16], ids[17]]));
      expect(h.queue[1], ids[16]);
      expect(h.queue.last, ids[17]);
      expect(h.session.addedByYouSongIds, {ids[16]});
      expect(h.session.addedToEndSongIds, {ids[17]});
    });

    test('several songs added again come along', () async {
      final next = [ids[16], ids[17]];
      final toEnd = [ids[18], ids[19]];
      Future<void> add() async {
        await h.controller.playAllNext(next);
        await h.controller.addAllToEnd(toEnd);
      }

      await add();
      duringTheFirst(add);
      await playListBShuffled();
      expect(h.queue, unorderedEquals([...listB, ...next, ...toEnd]));
      expect(h.queue.sublist(1, 3), next);
      expect(h.queue.sublist(h.queue.length - 2), toEnd);
    });

    test('songs whose adding is undone, or that are removed, do not come along', () async {
      await h.controller.playNext(ids[16]);
      duringTheFirst(() async {
        await (await h.controller.playNext(ids[16]))();
        await (await h.controller.addToEnd(ids[17])).$2();
        await (await h.controller.playAllNext([ids[18]]))!();
        await (await h.controller.addAllToEnd([ids[18]]))!();
        await h.controller.addToEnd(ids[19]);
        await h.controller.removeAt(h.queue.length - 1);
        await h.controller.playNext(ids[3]);
        await h.controller.clearAddedByYou();
      });
      await playListBShuffled();
      expect(h.queue, unorderedEquals(listB));
    });

    test('songs put back by the undo of a removal come along', () async {
      duringTheFirst(() async {
        await h.controller.playNext(ids[16]);
        await (await h.controller.clearAddedByYou()).$2();
        await h.controller.addToEnd(ids[17]);
        await (await h.controller.removeAt(h.queue.length - 1))();
      });
      await playListBShuffled();
      expect(h.queue, unorderedEquals([...listB, ids[16], ids[17]]));
    });

    test('a song that was added and plays by now stays with the list before', () async {
      duringTheFirst(() async {
        await h.controller.playNext(ids[16]);
        await h.player.skipToNext();
      });
      await playListBShuffled();
      expect(h.queue, unorderedEquals(listB));
    });

    test('Add to end and then Play next is one song, which plays next', () async {
      duringTheFirst(() async {
        await h.controller.addToEnd(ids[16]);
        await h.controller.playNext(ids[16]);
      });
      await playListBShuffled();
      expect(h.queue, unorderedEquals([...listB, ids[16]]));
      expect(h.queue[1], ids[16]);
    });

    test('a list started meanwhile wins', () async {
      final listC = ids.sublist(15, 20);
      duringTheFirst(() => h.controller.playSongs(listC, listName: 'Slow Morning'));
      expect(await playListBShuffled(), isFalse);
      expect(h.queue, listC);
      expect(h.session.listName, 'Slow Morning');
      expect(h.session.shuffleKind, ShuffleKind.off);
    });

    test('the list asked for last wins, also when the one before is ready first', () async {
      final listC = ids.sublist(15, 20);
      late Future<void> second;
      duringTheFirst(() async {
        second = h.controller.playShuffled(
          listC,
          listName: 'Slow Morning',
          kind: ShuffleKind.similarity,
        );
      });
      await playListBShuffled();
      await second;
      expect(h.queue, unorderedEquals(listC));
      expect(h.session.listName, 'Slow Morning');
    });
  });

  group('shuffling the whole library', () {
    Future<bool> shuffleLibrary() =>
        h.controller.shuffleWholeLibrary(listName: 'Whole library', kind: ShuffleKind.similarity);

    test('songs added meanwhile stay', () async {
      duringTheFirst(addSongs);
      expect(await shuffleLibrary(), isTrue);
      expect(h.queue, unorderedEquals([...ids, ids[26]]));
      expect(h.queue.take(2), [listA.first, ids[25]]);
      expect(h.queue.last, ids[26]);
      expect(h.session.addedByYouSongIds, {ids[25]});
      expect(h.session.addedToEndSongIds, {ids[26]});
      expect(h.session.listName, 'Whole library');
    });

    test('the next song starts meanwhile: it plays on and does not come again', () async {
      duringTheFirst(() => h.player.skipToNext());
      await shuffleLibrary();
      expect(h.player.state.currentSongId, listA[1]);
      expect(h.queue.take(2), listA.take(2));
      expect(h.queue.skip(2), unorderedEquals([...ids]..remove(listA[1])));
    });

    test('a list started meanwhile wins', () async {
      duringTheFirst(() => h.controller.playSongs(listB, listName: 'Night Drive'));
      expect(await shuffleLibrary(), isFalse);
      expect(h.queue, listB);
      expect(h.session.listName, 'Night Drive');
      expect(h.session.isWholeLibrary, isFalse);
    });

    test('with nothing playing, a song added while the library is read comes along', () async {
      await player.setQueue(const []);
      await pumpEventQueue();
      final shuffling = shuffleLibrary();
      // Song 3 plays at once in the empty queue; song 4 is the one that comes next.
      await h.controller.playAllNext([ids[3], ids[4]]);
      expect(await shuffling, isTrue);
      expect(h.queue, unorderedEquals(ids));
      expect(h.queue[1], ids[4]);
      expect(h.session.addedByYouSongIds, {ids[4]});
      expect(h.session.isWholeLibrary, isTrue);
    });
  });
}
