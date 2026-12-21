import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/shuffle/list_source.dart';
import 'package:music_player/core/shuffle/shuffle_choice.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/player_bar/player_controller.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/models.dart';

import 'player_test_kit.dart';

/// Android ended the app while it was away; the app opens again with an empty player. It shows
/// the last queue, song and position, paused, with its "Playing from" (user, 2026-12-21: "it
/// forgot what I was playing").
void main() {
  late PlayerHarness h;
  late InMemorySettingsStore settings;

  setUp(() async {
    settings = InMemorySettingsStore();
    h = await PlayerHarness.start(
      overrides: [sharedSettingsStoreProvider.overrideWithValue(settings)],
    );
    addTearDown(h.dispose);
  });

  /// The app process starts again: the playback service saved [h]'s queue, the player is empty.
  Future<(ProviderContainer, FakePlayerService)> startAfterAndroidEndedIt({
    bool isSaved = true,
  }) async {
    final before = h.player.state;
    final player = FakePlayerService();
    if (isSaved) {
      player.savedQueue = (
        items: h.player.queue,
        index: before.currentIndex,
        positionMs: before.positionMs,
        repeatMode: before.repeatMode,
      );
    }
    final container = ProviderContainer(
      overrides: [
        ...playerOverrides(h.db, player),
        sharedSettingsStoreProvider.overrideWithValue(settings),
      ],
    );
    addTearDown(() {
      container.dispose();
      player.dispose();
    });
    container.read(playerControllerProvider.notifier);
    await pumpEventQueue();
    return (container, player);
  }

  test('the last queue, song and position come back paused, with "Playing from"', () async {
    await h.controller.playSongs(
      h.songIds,
      listName: 'Road trip',
      startIndex: 3,
      source: ListSource.playlist,
      listId: 4,
    );
    await h.player.seekTo(61000);
    await h.player.pause();
    await h.player.setRepeatMode(RepeatMode.all);
    await pumpEventQueue();

    final (container, player) = await startAfterAndroidEndedIt();
    final state = player.state;
    expect(state.queueSongIds, h.songIds);
    expect(state.currentIndex, 3);
    expect(state.positionMs, 61000);
    expect(state.repeatMode, RepeatMode.all);
    expect(state.isPlaying, isFalse, reason: 'never starts the sound by itself');
    final session = container.read(playerControllerProvider);
    expect(session.listName, 'Road trip');
    expect(session.source, ListSource.playlist);
    expect(session.listId, 4);
  });

  test('a shuffled queue comes back in its shuffled order, with shuffle on', () async {
    await h.controller.playShuffled(h.songIds, listName: 'Road trip', kind: ShuffleKind.random);
    await h.player.pause();
    await pumpEventQueue();
    final shuffledOrder = h.player.state.queueSongIds;

    final (container, player) = await startAfterAndroidEndedIt();
    expect(player.state.queueSongIds, shuffledOrder);
    final session = container.read(playerControllerProvider);
    expect(session.shuffleKind, ShuffleKind.random);
    expect(session.listSongIds, h.songIds, reason: 'turning shuffle off puts the list order back');
  });

  test('with nothing saved, the app starts empty', () async {
    await h.controller.playSongs(h.songIds, listName: 'Road trip');
    await pumpEventQueue();
    final (container, player) = await startAfterAndroidEndedIt(isSaved: false);
    expect(player.state.hasQueue, isFalse);
    expect(container.read(playerControllerProvider).listName, isNull);
  });
}
