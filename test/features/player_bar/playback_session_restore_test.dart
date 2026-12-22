import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/shuffle/shuffle_choice.dart';
import 'package:music_player/data/settings/key_value_settings.dart';
import 'package:music_player/data/settings/playback_session_store.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/player_bar/player_controller.dart';
import 'package:music_player/features/player_bar/song_queue_items.dart';

import 'player_test_kit.dart';

/// The queue lives in the Kotlin playback service, which outlives the Flutter side. When the app
/// comes back, "Playing from" must come back with it (it was empty, 2026-12-06).
void main() {
  late PlayerHarness h;
  late InMemorySettingsStore settings;

  setUp(() async {
    settings = InMemorySettingsStore();
    h = await PlayerHarness.start(
      overrides: [sharedSettingsStoreProvider.overrideWithValue(settings)],
    );
  });
  tearDown(() => h.dispose());

  /// A fresh app on the same player and settings file, as after the app process restarted.
  Future<PlaybackSession> sessionAfterRestart() async {
    final restarted = ProviderContainer(
      overrides: [
        ...playerOverrides(h.db, h.player),
        sharedSettingsStoreProvider.overrideWithValue(settings),
      ],
    );
    addTearDown(restarted.dispose);
    restarted.read(playerControllerProvider);
    await pumpEventQueue();
    return restarted.read(playerControllerProvider);
  }

  test('"Playing from" and shuffle come back with the queue after a restart', () async {
    await h.controller.playShuffled(h.songIds, listName: 'Made-up Album', kind: ShuffleKind.random);
    await h.controller.playNext(h.queue.last);
    final before = h.session;
    await pumpEventQueue();

    final after = await sessionAfterRestart();

    expect(after.listName, 'Made-up Album');
    expect(after, before);
  });

  test('the songs added to the end come back with the queue after a restart', () async {
    await h.controller.playSongs(h.songIds.sublist(0, 3), listName: 'Made-up Album');
    await h.controller.addAllToEnd([h.songIds[5], h.songIds[6]]);
    await pumpEventQueue();

    final after = await sessionAfterRestart();

    expect(after.addedToEndSongIds, {h.songIds[5], h.songIds[6]});
  });

  test('which copy the user added comes back too, also from an older save', () async {
    final [a, b, c, ...] = h.songIds;
    await h.controller.playSongs([a, b, c, b], listName: 'Made-up Album');
    await h.controller.playNext(b);
    await h.controller.addToEnd(c);
    await h.controller.moveSong(
      (songId: c, queueIndex: 4),
      above: const [],
      below: [(songId: c, queueIndex: 2)],
    );
    expect(h.queue, [a, b, c, c, b]);
    final before = h.session;
    expect(before.playNextCopies, {(songId: b, copy: 0)});
    expect(before.addedToEndCopies, {(songId: c, copy: 0)});
    await pumpEventQueue();

    expect(await sessionAfterRestart(), before);

    final file = KeyValueSettings(settings);
    final saved = {...(await file.read(PlaybackSessionStore.sessionKey))! as Map<String, Object?>}
      ..remove('addedByYouCopyNumbers')
      ..remove('addedToEndCopyNumbers');
    await file.write(PlaybackSessionStore.sessionKey, saved);
    final fromOlder = await sessionAfterRestart();
    expect(fromOlder.playNextCopies, {(songId: b, copy: 0)});
    expect(fromOlder.addedToEndCopies, {(songId: c, copy: 1)}, reason: 'the last one');
  });

  test('a saved session from before this field still loads, with no marks', () async {
    final store = PlaybackSessionStore(KeyValueSettings(settings));
    await KeyValueSettings(
      settings,
    ).write(PlaybackSessionStore.sessionKey, {'listName': 'Old save'});

    final saved = await store.read();

    expect(saved?.addedToEndSongIds, isEmpty);
  });

  test('a queue of other songs does not get the saved name', () async {
    await h.controller.playSongs(h.songIds.sublist(0, 2), listName: 'Made-up Album');
    await pumpEventQueue();
    // Something outside the app's lists (the car) replaced the queue with other songs.
    final others = await h.db.songQueries.songsByIds(h.songIds.sublist(4));
    await h.player.setQueue([for (final song in others) queueItemForSong(song)]);

    expect((await sessionAfterRestart()).listName, isNull);
  });

  test('an empty player does not get the saved name', () async {
    await h.controller.playSongs(h.songIds, listName: 'Made-up Album');
    await pumpEventQueue();
    await h.player.setQueue(const []);

    expect((await sessionAfterRestart()).listName, isNull);
  });
}
