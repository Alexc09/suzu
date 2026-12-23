import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/shuffle/shuffle_choice.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/player_bar/player_controller.dart';
import 'package:music_player/platform/models.dart';

import 'player_test_kit.dart';

/// Shuffle switched on and off in the middle of a list: it covers the whole list.
void main() {
  late PlayerHarness h;
  late List<int> ids;
  late List<int> list;

  setUp(() async {
    h = await PlayerHarness.start(songCount: 24);
    await seedClusterEmbeddings(h, clusterCount: 3);
    ids = h.songIds;
    list = ids.sublist(0, 18);
  });
  tearDown(() => h.dispose());

  /// Song 17 of 18, 1 s in.
  Future<void> playSong17() async {
    await h.controller.playSongs(list, listName: 'Road trip', startIndex: 16);
    h.timers.fire(2);
    await pumpEventQueue();
    h.playEvents.clear();
  }

  List<int> heard() => h.queue.sublist(0, h.player.state.currentIndex);
  List<int> toCome() => h.queue.sublist(h.player.state.currentIndex + 1);

  for (final kind in [ShuffleKind.random, ShuffleKind.similarity]) {
    group('$kind', () {
      test('mixes all 17 other songs, and the song that plays goes on', () async {
        await playSong17();
        final commands = h.player.commandCount;
        await h.controller.setShuffle(kind);
        await pumpEventQueue();
        expect(h.player.commandCount - commands, 3, reason: 'two reads and one change');
        expect(h.player.state.currentSongId, list[16]);
        expect(h.player.state.positionMs, 1000);
        expect(h.playEvents, isEmpty);
        expect(heard(), isEmpty);
        expect(toCome(), unorderedEquals([...list]..removeAt(16)));
        expect(toCome(), isNot([...list]..removeAt(16)));
      });

      test('off puts the list back around the song that plays by then', () async {
        await playSong17();
        await h.controller.setShuffle(kind);
        await h.controller.setShuffle(ShuffleKind.off);
        expect(h.queue, list);
        expect(h.player.state.currentIndex, 16);

        await h.controller.setShuffle(kind);
        for (var i = 0; i < 5; i++) {
          await h.player.skipToNext();
        }
        final playing = h.player.state.currentSongId!;
        await h.controller.setShuffle(ShuffleKind.off);
        expect(h.queue, list);
        expect(h.player.state.currentSongId, playing);
        expect(h.player.state.currentIndex, list.indexOf(playing));
      });

      test('off does the same for a list that was started shuffled', () async {
        await h.controller.playShuffled(list, listName: 'Road trip', kind: kind);
        await h.player.skipToNext();
        await h.player.skipToNext();
        final playing = h.player.state.currentSongId!;
        await h.controller.setShuffle(ShuffleKind.off);
        expect(h.queue, list);
        expect(h.player.state.currentIndex, list.indexOf(playing));
      });

      test('works on the last song of the list, with every Repeat', () async {
        for (final repeat in RepeatMode.values) {
          await h.controller.playSongs(list, listName: 'Road trip', startIndex: 17);
          await h.player.setRepeatMode(repeat);
          await h.controller.setShuffle(kind);
          expect(h.player.state.currentIndex, 0);
          expect(toCome(), unorderedEquals(list.take(17)));
          expect(h.player.state.repeatMode, repeat);
        }
      });
    });
  }

  test('by similarity goes on from the song that plays', () async {
    await playSong17();
    await h.controller.setShuffle(ShuffleKind.similarity);
    // Songs 2, 5, 8, 11 and 14 sound like song 17.
    expect(clustersOf(h, toCome().take(2).toList(), 3), [1, 1]);
  });

  test('between the two kinds the songs heard do not come again', () async {
    await playSong17();
    await h.controller.setShuffle(ShuffleKind.random);
    for (var i = 0; i < 4; i++) {
      await h.player.skipToNext();
    }
    final before = h.queue.sublist(0, 5);
    final left = toCome();
    for (final kind in [ShuffleKind.similarity, ShuffleKind.random, ShuffleKind.random]) {
      await h.controller.setShuffle(kind);
      expect(h.queue.sublist(0, 5), before);
      expect(toCome(), unorderedEquals(left));
    }
  });

  test('quick taps through all kinds and back mix the whole list once', () async {
    await playSong17();
    final taps = [
      h.controller.setShuffle(ShuffleKind.random),
      h.controller.setShuffle(ShuffleKind.similarity),
      h.controller.setShuffle(ShuffleKind.off),
      h.controller.setShuffle(ShuffleKind.random),
      h.controller.setShuffle(ShuffleKind.similarity),
    ];
    expect((await Future.wait(taps)).last, isTrue);
    expect(heard(), isEmpty);
    expect(h.queue, unorderedEquals(list));
    await Future.wait([
      h.controller.setShuffle(ShuffleKind.off),
      h.controller.setShuffle(ShuffleKind.random),
      h.controller.setShuffle(ShuffleKind.off),
    ]);
    expect(h.queue, list);
  });

  test('songs put to play next come first, songs added to the end stay marked', () async {
    await h.controller.playSongs(list, listName: 'Road trip', startIndex: 10);
    await h.controller.addToEnd(ids[20]);
    await h.controller.addToEnd(list[1]); // Heard before, and once more.
    await h.controller.playNext(ids[21]);
    await h.controller.playNext(list[2]); // Heard before too.
    await h.controller.setShuffle(ShuffleKind.random);
    expect(h.queue.take(3), [list[10], list[2], ids[21]]);
    expect(h.queue, unorderedEquals([...list, ids[21], ids[20], list[1]]));
    expect(h.session.addedByYouSongIds, {list[2], ids[21]});
    expect(h.session.addedToEndSongIds, {ids[20], list[1]});

    await h.controller.setShuffle(ShuffleKind.off);
    final others = [...list]..remove(list[2]);
    expect(heard(), others.take(9));
    expect(toCome().take(9), [list[2], ids[21], ...others.skip(10)]);
    expect(toCome().skip(9), unorderedEquals([ids[20], list[1]]));
    expect(h.session.addedByYouSongIds, {list[2], ids[21]});
    expect(h.session.addedToEndCopies, {(songId: ids[20], copy: 0), (songId: list[1], copy: 1)});
  });

  test('songs the user removed stay away, on and off', () async {
    await h.controller.playSongs(list, listName: 'Road trip', startIndex: 5);
    await h.controller.removeAt(12);
    await h.controller.removeAt(2);
    final left = [...list]
      ..removeAt(12)
      ..removeAt(2);
    await h.controller.setShuffle(ShuffleKind.random);
    expect(h.queue, unorderedEquals(left));
    final removed = h.queue[7];
    await h.controller.removeAt(7);
    await h.controller.setShuffle(ShuffleKind.off);
    expect(h.queue, [...left]..remove(removed));
  });

  test('a song added by hand that plays: the list goes on where it was', () async {
    await h.controller.playSongs(list, listName: 'Road trip', startIndex: 5);
    await h.controller.setShuffle(ShuffleKind.random);
    await h.player.skipToNext();
    final last = h.player.state.currentSongId!;
    await h.controller.playNext(ids[22]);
    await h.player.skipToNext();
    await h.controller.setShuffle(ShuffleKind.off);
    final place = list.indexOf(last) + 1;
    expect(h.queue, [...list.take(place), ids[22], ...list.skip(place)]);
    expect(h.player.state.currentSongId, ids[22]);

    // On again: the added song is the one that plays, all of the list comes.
    await h.controller.setShuffle(ShuffleKind.random);
    expect(h.queue.first, ids[22]);
    expect(toCome(), unorderedEquals(list));
    // Heard, it is no song of the list: it does not come again.
    await h.player.skipToNext();
    await h.controller.setShuffle(ShuffleKind.off);
    await h.controller.setShuffle(ShuffleKind.random);
    expect(heard(), [ids[22]]);
    expect(toCome(), hasLength(17));
  });

  test('a song that is in the list twice never comes right after itself', () async {
    final [a, b, c, d, ...] = ids;
    final twice = [a, b, a, c, a, d];
    for (var start = 0; start < twice.length; start++) {
      for (var round = 0; round < 20; round++) {
        await h.controller.playSongs(twice, listName: 'Road trip', startIndex: start);
        await h.controller.setShuffle(ShuffleKind.random);
        final queue = h.queue;
        expect(queue, unorderedEquals(twice));
        for (var i = 1; i < queue.length; i++) {
          expect(queue[i], isNot(queue[i - 1]), reason: 'from $start: $queue');
        }
        await h.controller.setShuffle(ShuffleKind.off);
        expect(h.queue, twice);
      }
    }
  });

  test('the next song starts meanwhile: the one before it comes again in the mix', () async {
    await playSong17();
    final shuffle = h.controller.setShuffle(ShuffleKind.similarity);
    await h.player.skipToNext();
    await shuffle;
    expect(h.player.state.currentSongId, list[17]);
    expect(heard(), isEmpty);
    expect(h.queue, unorderedEquals(list));
  });

  test('"previous" starts the song again: there is none before it', () async {
    await playSong17();
    await h.controller.setShuffle(ShuffleKind.random);
    await h.player.skipToPrevious();
    expect(h.player.state.currentSongId, list[16]);
    expect(h.player.state.positionMs, 0);
  });

  test('a song whose row is gone is left out, and the marks stay right', () async {
    await playSong17();
    await h.controller.addToEnd(ids[20]);
    await (h.db.delete(h.db.songs)..where((song) => song.id.equals(list[3]))).go();
    await h.controller.setShuffle(ShuffleKind.random);
    final left = [...list]..removeAt(3);
    expect(h.queue, unorderedEquals([...left, ids[20]]));
    expect(h.session.addedToEndSongIds, {ids[20]});
    await h.controller.setShuffle(ShuffleKind.off);
    expect(h.queue, [...left, ids[20]]);
  });

  test('the whole library after another list, and off: every song once', () async {
    await h.controller.playSongs(list, listName: 'Road trip', startIndex: 5);
    await h.controller.shuffleWholeLibrary(listName: 'Whole library', kind: ShuffleKind.random);
    await h.controller.setShuffle(ShuffleKind.off);
    expect(h.queue, h.session.listSongIds);
    expect(h.queue, unorderedEquals(ids));
  });

  test('a heard song that a scan no longer found does not come back', () async {
    await playSong17();
    await h.container.read(libraryRepositoryProvider).setSongsMissing([ids[0]], isMissing: true);
    await h.controller.setShuffle(ShuffleKind.random);
    expect(toCome(), unorderedEquals(list.sublist(1)..remove(list[16])));
  });

  test('the mixed queue and the order of its list come back after a restart', () async {
    await playSong17();
    await h.controller.setShuffle(ShuffleKind.random);
    final mixed = h.queue;
    h.container.invalidate(playerControllerProvider);
    h.container.read(playerControllerProvider);
    await h.controller.restored;
    expect(h.session.shuffleKind, ShuffleKind.random);
    expect(h.queue, mixed);
    await h.controller.setShuffle(ShuffleKind.off);
    expect(h.queue, list);
  });
}
