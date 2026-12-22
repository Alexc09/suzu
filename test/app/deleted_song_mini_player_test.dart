import 'dart:async';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/delete/song_deleter.dart';
import 'package:music_player/features/player_bar/mini_player_view_model.dart';
import 'package:music_player/platform/artwork_cache.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_song_trash_service.dart';
import 'package:music_player/platform/providers.dart';
import '../core/wait_until.dart';
import '../features/player_bar/player_test_kit.dart';

class SlowCovers extends FakeLibraryService {
  SlowCovers() : super(isPermissionGranted: true);

  /// While set, a cover comes only when it is completed.
  Completer<void>? gate;
  @override
  Future<Uint8List?> loadArtwork(int mediaStoreId, int sizePx) async {
    await gate?.future;
    return super.loadArtwork(mediaStoreId, sizePx);
  }
}

void main() {
  test('deleting the only song of the queue takes the mini player away', () async {
    final covers = SlowCovers();
    final h = await PlayerHarness.start(
      library: covers,
      overrides: [songTrashServiceProvider.overrideWithValue(FakeSongTrashService())],
    );
    addTearDown(h.dispose);
    h.container.listen(miniPlayerViewModelProvider, (_, _) {});
    await h.controller.playSongs([h.songIds.first], listName: 'Road trip');
    await waitUntil(
      () => h.container.read(miniPlayerViewModelProvider)?.title == 'Paper Lanterns',
      'the mini player',
    );
    h.container.read(artworkCacheProvider).clear(); // Its cover is no longer in the cache.
    final cover = covers.gate = Completer<void>();
    await h.container.read(songDeleterProvider).delete([h.songIds.first]);
    await waitUntil(() => h.queue.isEmpty, 'the empty queue');
    await waitUntil(() => h.container.read(miniPlayerViewModelProvider) == null, 'no mini player');
    cover.complete(); // Comes only now, after the song is gone.
    await pumpEventQueue();
    expect(h.queue, isEmpty);
    expect(h.container.read(miniPlayerViewModelProvider), isNull);
  });
}
