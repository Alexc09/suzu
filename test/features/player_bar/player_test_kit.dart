import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/player_bar/player_controller.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';

import '../../data/test_kit.dart';
import '../../platform/platform_test_kit.dart';

/// Made-up songs for player and queue tests, three artists taking turns.
const harnessTitles = [
  'Paper Lanterns',
  'Blue Static',
  'Quiet Harbour',
  'Neon Orchard',
  'Velvet Tram',
  'Copper Moth',
  'Salt Kite',
  'Glass Meadow',
  'Paper Comet',
  'Slow Lighthouse',
];
const harnessArtists = ['Made-up Band', 'Imaginary Duo', 'Pretend Singer'];

/// An in-memory library, a [FakePlayerService] on hand-fired timers, and a container with
/// [PlayerController] already listening to the player. Dispose in `tearDown`.
class PlayerHarness {
  PlayerHarness._(this.db, this.timers, this.player, this.container, this.songIds) {
    player.playEvents.listen(playEvents.add);
    container.read(playerControllerProvider.notifier); // Starts following the player.
  }

  /// Seeds [songCount] made-up songs. [library] replaces the plain fake (no covers); [player]
  /// replaces the plain fake player, made with the harness's timers; [random] the shuffles' own.
  static Future<PlayerHarness> start({
    int songCount = 8,
    int seed = 7,
    Random? random,
    LibraryService? library,
    FakePlayerService Function(PeriodicTimerFactory periodicTimer)? player,
    List<Override> overrides = const [],
    AppDatabase? database,
  }) async {
    final db = database ?? inMemoryDatabase();
    final ids = await seedSongs(db, [
      for (var i = 0; i < songCount; i++)
        scannedSong(
          i + 1,
          title: i < harnessTitles.length ? harnessTitles[i] : 'Made-up Song ${i + 1}',
          artist: harnessArtists[i % harnessArtists.length],
          album: 'Album ${i % harnessArtists.length}',
        ),
    ]);
    final timers = ManualTimers();
    final fake = player?.call(timers.create) ?? FakePlayerService(periodicTimer: timers.create);
    final container = ProviderContainer(
      overrides: [
        ...playerOverrides(db, fake, seed: seed, random: random, library: library),
        ...overrides,
      ],
    );
    return PlayerHarness._(db, timers, fake, container, ids);
  }

  final AppDatabase db;
  final ManualTimers timers;
  final FakePlayerService player;
  final ProviderContainer container;

  /// The seeded songs' ids, in seed order.
  final List<int> songIds;

  /// Every play event (skipped / completed) the player sent.
  final List<SongPlayEvent> playEvents = [];

  PlayerController get controller => container.read(playerControllerProvider.notifier);
  PlaybackSession get session => container.read(playerControllerProvider);
  List<int> get queue => player.state.queueSongIds;

  Future<void> dispose() async {
    container.dispose();
    player.dispose();
    await db.close();
  }
}

/// The overrides that put [db] and [player] behind the app's providers, with smart shuffle's
/// random source fixed by [seed].
List<Override> playerOverrides(
  AppDatabase db,
  FakePlayerService player, {
  int seed = 7,
  Random? random,
  LibraryService? library,
}) => [
  databaseProvider.overrideWithValue(db),
  playerServiceProvider.overrideWithValue(player),
  libraryServiceProvider.overrideWithValue(
    library ?? FakeLibraryService(isPermissionGranted: true),
  ),
  playerRandomProvider.overrideWithValue(random ?? Random(seed)),
];

/// Gives every song of [h] made-up AI tags whose embedding points along axis `index %
/// clusterCount`, so songs of one axis are similar (but not one recording). Songs at [untaggedIndexes] get none.
Future<void> seedClusterEmbeddings(
  PlayerHarness h, {
  required int clusterCount,
  Set<int> untaggedIndexes = const {},
}) async {
  final random = Random(1);
  await h.db.transaction(() async {
    for (var i = 0; i < h.songIds.length; i++) {
      if (untaggedIndexes.contains(i)) continue;
      await seedAnalysis(
        h.db,
        h.songIds[i],
        embedding: axisEmbedding(i % clusterCount, random, dimensions: 40, noise: 0.3),
      );
    }
  });
}

/// The cluster (embedding axis) of each song of [h] in [songIds], as seeded by
/// [seedClusterEmbeddings].
List<int> clustersOf(PlayerHarness h, List<int> songIds, int clusterCount) => [
  for (final id in songIds) h.songIds.indexOf(id) % clusterCount,
];

/// The fake player, with [replaceUpcoming] and [replaceAroundCurrent] held back until [hold] completes, or failing with
/// [failure]; [setQueue] is held back by [setQueueHold] or fails with [setQueueFailure],
/// [getState] by [getStateHold] and [restoreSavedQueue] by [restoreHold]. [moveItem] waits for
/// [moveHold], or fails with [moveFailure]; [states] tells of changes only after [statesHold].
class HeldQueuePlayer extends FakePlayerService {
  HeldQueuePlayer({super.periodicTimer});

  Completer<void>? hold;
  Object? failure;
  Completer<void>? setQueueHold;
  Object? setQueueFailure;
  Completer<void>? getStateHold;
  Completer<void>? restoreHold;
  Completer<void>? moveHold;
  Object? moveFailure;
  Completer<void>? statesHold;
  int replaceCount = 0;

  @override
  Future<bool> restoreSavedQueue() async {
    await restoreHold?.future;
    return super.restoreSavedQueue();
  }

  @override
  Stream<PlayerState> get states => super.states.asyncMap((state) async {
    await statesHold?.future;
    return state;
  });

  @override
  Future<void> moveItem(int from, int to) async {
    await moveHold?.future;
    final error = moveFailure;
    if (error != null) throw error;
    return super.moveItem(from, to);
  }

  @override
  Future<PlayerState> getState() async {
    await getStateHold?.future;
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
    final error = setQueueFailure;
    if (error != null) throw error;
    await super.setQueue(
      items,
      startIndex: startIndex,
      startPositionMs: startPositionMs,
      playWhenReady: playWhenReady,
      openedFileId: openedFileId,
    );
    // The queue is there; the answer is still on its way.
    await setQueueHold?.future;
  }

  @override
  Future<void> replaceUpcoming(int fromIndex, List<QueueItem> items) async {
    replaceCount++;
    await hold?.future;
    final error = failure;
    if (error != null) throw error;
    return super.replaceUpcoming(fromIndex, items);
  }

  @override
  Future<void> replaceAroundCurrent(
    int currentIndex, {
    required List<QueueItem> before,
    required int fromIndex,
    required List<QueueItem> upcoming,
  }) async {
    replaceCount++;
    await hold?.future;
    final error = failure;
    if (error != null) throw error;
    return super.replaceAroundCurrent(
      currentIndex,
      before: before,
      fromIndex: fromIndex,
      upcoming: upcoming,
    );
  }
}
