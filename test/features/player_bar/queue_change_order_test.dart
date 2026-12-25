import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/shuffle/list_source.dart';
import 'package:music_player/core/shuffle/shuffle_choice.dart';
import 'package:music_player/data/logic/similarity.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/sound_repository.dart';
import 'package:music_player/data/settings/playback_session_store.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/features/player_bar/player_controller.dart';
import 'package:music_player/platform/models.dart';

import 'player_test_kit.dart';

/// Writes each call down in [calls] as it comes in, with the songs it brings.
class _LoggedPlayer extends HeldQueuePlayer {
  _LoggedPlayer(this.calls, {super.periodicTimer});

  final List<String> calls;

  /// Holds [setQueue] back before the queue changes.
  Completer<void>? beforeSetQueue;

  static String _idsOf(List<QueueItem> items) => items.map((item) => item.songId).join(' ');

  @override
  Future<PlayerState> getState() {
    calls.add('getState');
    return super.getState();
  }

  @override
  Future<void> setQueue(
    List<QueueItem> items, {
    int startIndex = 0,
    int startPositionMs = 0,
    bool playWhenReady = true,
    int? openedFileId,
  }) async {
    calls.add('setQueue ${_idsOf(items)}');
    await beforeSetQueue?.future;
    return super.setQueue(
      items,
      startIndex: startIndex,
      startPositionMs: startPositionMs,
      playWhenReady: playWhenReady,
      openedFileId: openedFileId,
    );
  }

  @override
  Future<void> replaceUpcoming(int fromIndex, List<QueueItem> items) {
    calls.add('replaceUpcoming from $fromIndex: ${_idsOf(items)}');
    return super.replaceUpcoming(fromIndex, items);
  }

  @override
  Future<void> replaceAroundCurrent(
    int currentIndex, {
    required List<QueueItem> before,
    required int fromIndex,
    required List<QueueItem> upcoming,
  }) {
    calls.add(
      'replaceAround $currentIndex: ${_idsOf(before)} | from $fromIndex: ${_idsOf(upcoming)}',
    );
    return super.replaceAroundCurrent(
      currentIndex,
      before: before,
      fromIndex: fromIndex,
      upcoming: upcoming,
    );
  }

  @override
  Future<void> append(List<QueueItem> items) {
    calls.add('append ${_idsOf(items)}');
    return super.append(items);
  }

  @override
  Future<void> insertNext(List<QueueItem> items) {
    calls.add('insertNext ${_idsOf(items)}');
    return super.insertNext(items);
  }

  @override
  Future<void> moveItem(int from, int to) {
    calls.add('moveItem $from to $to');
    return super.moveItem(from, to);
  }

  @override
  Future<void> removeItem(int index) {
    calls.add('removeItem $index');
    return super.removeItem(index);
  }

  @override
  Future<bool> restoreSavedQueue() {
    calls.add('restoreSavedQueue');
    return super.restoreSavedQueue();
  }
}

class _LoggedSessionStore extends PlaybackSessionStore {
  _LoggedSessionStore(super.settings, this.calls);

  final List<String> calls;

  @override
  Future<void> save(SavedPlaybackSession? session) {
    calls.add('save ${session?.listName}, ${session?.shuffleKind.name}');
    return super.save(session);
  }
}

/// Runs [meanwhile] once, while an order by similarity is worked out.
class _BusySoundRepository extends SoundRepository {
  _BusySoundRepository(super.db, super.clock, super.tuning);

  Future<void> Function()? meanwhile;

  @override
  Future<EmbeddingMatrix> embeddingMatrix() async {
    final action = meanwhile;
    meanwhile = null;
    await action?.call();
    return super.embeddingMatrix();
  }
}

/// The exact calls to the player and the saves of the session, in order, when changes of the queue
/// overlap. The songs have the ids 1 to 12.
void main() {
  late PlayerHarness h;
  late _LoggedPlayer player;
  late _BusySoundRepository sound;
  late List<String> calls;
  const listA = [1, 2, 3, 4, 5, 6];
  const listB = [8, 9, 10];

  setUp(() async {
    calls = [];
    h = await PlayerHarness.start(
      songCount: 12,
      player: (timers) => player = _LoggedPlayer(calls, periodicTimer: timers),
      overrides: [
        soundRepositoryProvider.overrideWith(
          (ref) => sound = _BusySoundRepository(
            ref.watch(databaseProvider),
            ref.watch(clockProvider),
            ref.watch(tuningProvider),
          ),
        ),
        playbackSessionStoreProvider.overrideWith(
          (ref) => _LoggedSessionStore(ref.watch(keyValueSettingsProvider), calls),
        ),
      ],
    );
    h.container.read(soundRepositoryProvider);
    expect(h.songIds, [for (var id = 1; id <= 12; id++) id]);
    await h.controller.playSongs(listA, listName: 'A', startIndex: 2);
    await pumpEventQueue();
    calls.clear();
  });
  tearDown(() => h.dispose());

  /// Shuffle turned on for list A: read, read again as an edit, written.
  const firstTap = [
    'save A, random',
    'getState',
    'getState',
    'replaceAround 2:  | from 3: 6 5 4 2 1',
  ];
  const threeTapsCalls = [...firstTap, 'save A, off', 'save A, random'];

  Future<void> playB() => h.controller.playSongs(listB, listName: 'B');

  /// Shuffle turned on, whose change the player still works on, and two more taps that wait.
  Future<({Future<bool> first, Future<bool> second, Future<bool> third})> threeTaps() async {
    player.hold = Completer<void>();
    final first = h.controller.setShuffle(ShuffleKind.random);
    await pumpEventQueue();
    final second = h.controller.setShuffle(ShuffleKind.off);
    final third = h.controller.setShuffle(ShuffleKind.random);
    return (first: first, second: second, third: third);
  }

  void release() => player.hold!.complete();

  group('one change after another', () {
    test('on, the other kind and off', () async {
      expect(await h.controller.setShuffle(ShuffleKind.random), isTrue);
      expect(await h.controller.setShuffle(ShuffleKind.similarity), isTrue);
      expect(await h.controller.setShuffle(ShuffleKind.off), isTrue);
      expect(await h.controller.setShuffle(ShuffleKind.off), isTrue);
      expect(h.queue, listA);
      expect(calls, [
        ...firstTap,
        'save A, similarity',
        'getState',
        'getState',
        'replaceUpcoming from 1: 6 5 1 4 2',
        'save A, off',
        'getState',
        'replaceAround 0: 1 2 | from 1: 4 5 6',
      ]);
    });

    test('a list that is played shuffled', () async {
      expect(
        await h.controller.playShuffled(listB, listName: 'B', kind: ShuffleKind.random),
        isTrue,
      );
      expect(calls, ['setQueue 8 10 9', 'save B, random']);
    });

    test('the whole library', () async {
      expect(
        await h.controller.shuffleWholeLibrary(listName: 'All', kind: ShuffleKind.random),
        isTrue,
      );
      expect(h.queue.take(3), [1, 2, 3]);
      expect(calls, [
        'getState',
        'getState',
        'replaceUpcoming from 3: 6 12 2 11 9 8 10 7 5 1 4',
        'save All, random',
      ]);
    });
  });

  group('two fast taps', () {
    test('on and off at once', () async {
      final on = h.controller.setShuffle(ShuffleKind.random);
      final off = h.controller.setShuffle(ShuffleKind.off);
      expect((await on, await off), (false, true));
      expect(h.queue, listA);
      expect(calls, ['save A, random', 'getState', 'save A, off']);
    });

    test('the same kind twice mixes twice', () async {
      final first = h.controller.setShuffle(ShuffleKind.random);
      final second = h.controller.setShuffle(ShuffleKind.random);
      expect((await first, await second), (true, true));
      expect(calls, [...firstTap, 'getState', 'getState', 'replaceUpcoming from 1: 6 2 1 4 5']);
    });

    test('the first fails: the second still runs, from the queue as it is', () async {
      player.hold = Completer<void>();
      player.failure = StateError('The player is gone');
      final first = h.controller.setShuffle(ShuffleKind.random);
      final failing = expectLater(first, throwsStateError);
      await pumpEventQueue();
      final second = h.controller.setShuffle(ShuffleKind.similarity);
      release();
      await failing;
      player.failure = null;
      expect(h.session.shuffleKind, ShuffleKind.similarity);
      expect(await second, isTrue);
      expect(calls.take(6), [...firstTap, 'save A, similarity', 'getState']);
      expect(calls.skip(6), ['getState', startsWith('replaceAround 2:  | from 3: ')]);
      // All songs of the list, so the whole list is mixed.
      expect(h.queue, unorderedEquals(listA));
      expect(h.player.state.currentIndex, 0);
    });
  });

  group('while two shuffle changes wait', () {
    test('without anything else only the last one runs', () async {
      final taps = await threeTaps();
      release();
      expect((await taps.first, await taps.second, await taps.third), (true, false, true));
      expect(calls, [
        ...threeTapsCalls,
        'getState',
        'getState',
        'replaceUpcoming from 1: 6 2 1 4 5',
      ]);
    });

    test('a new list plays as it is, and the changes for the list before are dropped', () async {
      final taps = await threeTaps();
      final playing = playB();
      await pumpEventQueue();
      expect(h.session.listName, 'A');
      release();
      await playing;
      expect((await taps.first, await taps.second, await taps.third), (true, false, false));
      await pumpEventQueue();
      expect(h.queue, listB);
      expect(h.session.listName, 'B');
      expect(h.session.shuffleKind, ShuffleKind.off);
      expect(calls, [...threeTapsCalls, 'setQueue 8 9 10', 'save B, off']);
    });

    test('a new list that does not start leaves the kind the queue has', () async {
      final taps = await threeTaps();
      player.setQueueFailure = StateError('The player is gone');
      final failing = expectLater(playB(), throwsStateError);
      await pumpEventQueue();
      release();
      await failing;
      await Future.wait([taps.first, taps.second, taps.third]);
      await pumpEventQueue();
      expect(h.session.listName, 'A');
      expect(h.session.shuffleKind, ShuffleKind.random);
      expect(h.queue, isNot(listA));
      expect(calls, [...threeTapsCalls, 'setQueue 8 9 10']);
    });

    test('a new list, and shuffle for it: only the new list is mixed again', () async {
      final taps = await threeTaps();
      final playing = playB();
      await pumpEventQueue();
      release();
      await playing;
      expect(await h.controller.setShuffle(ShuffleKind.random), isTrue);
      expect((await taps.second, await taps.third), (false, false));
      expect(h.queue, unorderedEquals(listB));
      expect(h.session.listName, 'B');
      expect(calls, [
        ...threeTapsCalls,
        'setQueue 8 9 10',
        'save B, off',
        'save B, random',
        'getState',
        'getState',
        'replaceUpcoming from 1: 10 9',
      ]);
    });

    test('a list played shuffled takes their place', () async {
      final taps = await threeTaps();
      final playing = h.controller.playShuffled(listB, listName: 'B', kind: ShuffleKind.random);
      await pumpEventQueue();
      release();
      expect(await playing, isTrue);
      expect((await taps.second, await taps.third), (false, false));
      expect(h.queue, unorderedEquals(listB));
      expect(calls, [...threeTapsCalls, 'getState', 'setQueue 9 10 8', 'save B, random']);
    });

    test('a list started from the car takes their place', () async {
      final taps = await threeTaps();
      h.controller.adoptServiceList(listB, listName: 'Car', source: ListSource.playlist, listId: 4);
      release();
      await Future.wait([taps.first, taps.second, taps.third]);
      await pumpEventQueue();
      expect(h.session.listName, 'Car');
      expect(h.session.shuffleKind, ShuffleKind.off);
      expect((await taps.second, await taps.third), (false, false));
      expect(calls, [...threeTapsCalls, 'save Car, off']);
    });

    test('a song removed meanwhile stays away', () async {
      final taps = await threeTaps();
      // Another order than the queue has then: that one would need no call.
      h.container.read(playerRandomProvider).nextInt(2);
      final removing = h.controller.removeAt(3);
      await pumpEventQueue();
      release();
      await removing;
      await Future.wait([taps.first, taps.second, taps.third]);
      expect(h.queue, unorderedEquals([1, 2, 3, 5, 6]));
      expect(calls, [
        ...threeTapsCalls,
        'getState',
        'getState',
        'removeItem 3',
        'getState',
        'getState',
        'replaceUpcoming from 1: 2 1 5 6',
      ]);
    });
  });

  group('shuffle tapped while a new list is on its way', () {
    test('the list comes, and is mixed', () async {
      player.setQueueHold = Completer<void>();
      final playing = playB();
      await pumpEventQueue();
      final shuffling = h.controller.setShuffle(ShuffleKind.random);
      await pumpEventQueue();
      player.setQueueHold!.complete();
      await playing;
      expect(await shuffling, isTrue);
      expect(h.session.listName, 'B');
      expect(h.session.shuffleKind, ShuffleKind.random);
      expect(h.session.listSongIds, listB);
      expect(h.queue.first, listB.first);
      expect(h.queue.toSet(), listB.toSet());
      expect(calls, [
        'setQueue 8 9 10',
        'save A, random',
        'getState',
        'save B, random',
        'getState',
        'replaceUpcoming from 1: 10 9',
      ]);
    });

    test('the list does not start: the queue before is mixed', () async {
      final failing = Completer<void>();
      player.beforeSetQueue = failing;
      final playing = expectLater(playB(), throwsStateError);
      await pumpEventQueue();
      final shuffling = h.controller.setShuffle(ShuffleKind.random);
      failing.completeError(StateError('The player is gone'));
      await playing;
      expect(h.session.listName, 'A');
      expect(h.session.shuffleKind, ShuffleKind.random);
      expect(await shuffling, isTrue);
      expect(calls, ['setQueue 8 9 10', ...firstTap]);
    });
  });

  group('while an order is worked out', () {
    test('a removed song stays away, and the order is worked out again', () async {
      sound.meanwhile = () => h.controller.removeAt(4);
      expect(await h.controller.setShuffle(ShuffleKind.similarity), isTrue);
      expect(h.queue, unorderedEquals([1, 2, 3, 4, 6]));
      expect(calls.where((call) => call.startsWith('replace')), hasLength(1));
      expect(calls.map((call) => call.split(' ').first), [
        'save',
        'getState',
        'getState',
        'removeItem',
        'getState',
        'getState',
        'replaceAround',
      ]);
    });

    test('an emptied queue leaves nothing to put in order', () async {
      sound.meanwhile = () => player.setQueue(const []);
      expect(await h.controller.setShuffle(ShuffleKind.similarity), isTrue);
      expect(h.queue, isEmpty);
      expect(calls, ['save A, similarity', 'getState', 'setQueue ', 'getState', 'getState']);
    });

    test('the app closes: nothing more goes to the player', () async {
      sound.meanwhile = () async => h.container.dispose();
      expect(await h.controller.setShuffle(ShuffleKind.similarity), isFalse);
      expect(calls, ['save A, similarity', 'getState']);
    });
  });

  test('the app opens again: the queue is read, then the session, which is saved again', () async {
    await h.controller.setShuffle(ShuffleKind.random);
    await h.controller.playNext(9);
    await pumpEventQueue();
    final session = h.session;
    calls.clear();
    h.container.invalidate(playerControllerProvider);
    expect(h.session, const PlaybackSession());
    await h.controller.restored;
    expect(h.session, session);
    expect(calls, ['getState', 'save A, random']);
    calls.clear();
    // The kind of the queue came back with it: off puts the list in order.
    expect(await h.controller.setShuffle(ShuffleKind.off), isTrue);
    expect(calls, ['save A, off', 'getState', 'replaceAround 0: 1 2 | from 2: 4 5 6']);
  });
}
