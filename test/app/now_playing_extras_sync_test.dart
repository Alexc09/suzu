import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/now_playing_extras_sync.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/platform/fake_now_playing_extras_service.dart';
import 'package:music_player/platform/now_playing_extras_service.dart';

import '../features/player_bar/player_test_kit.dart';

void main() {
  // Shuffle looks for the app's navigator to show its snackbar.
  TestWidgetsFlutterBinding.ensureInitialized();
  late PlayerHarness h;
  late FakeNowPlayingExtrasService extras;

  setUp(() async {
    extras = FakeNowPlayingExtrasService();
    h = await PlayerHarness.start(
      songCount: 6,
      overrides: [nowPlayingExtrasServiceProvider.overrideWithValue(extras)],
    );
    h.container.read(nowPlayingExtrasSyncProvider);
  });

  tearDown(() => h.dispose());

  Future<void> settle() => pumpEventQueue();

  Future<void> playList() async {
    await h.controller.playSongs(h.songIds, listName: 'Made-up list');
    await settle();
  }

  test('sends the song playing now with its heart and the shuffle state', () async {
    await settle();
    expect(extras.sentStates.last, (songId: null, isFavourite: false, isShuffleOn: false));

    await playList();
    expect(extras.sentStates.last, (songId: h.songIds[0], isFavourite: false, isShuffleOn: false));

    await h.container.read(favouritesRepositoryProvider).addFavourite(h.songIds[0]);
    await settle();
    expect(extras.sentStates.last, (songId: h.songIds[0], isFavourite: true, isShuffleOn: false));
  });

  test('Like on the notification adds the song to Favourites, and again takes it out', () async {
    await playList();
    final favourites = h.container.read(favouritesRepositoryProvider);

    extras.tap(LikeTapped(h.songIds[0]));
    await settle();
    expect(await favourites.isFavourite(h.songIds[0]), isTrue);
    expect(extras.sentStates.last.isFavourite, isTrue);

    extras.tap(LikeTapped(h.songIds[0]));
    await settle();
    expect(await favourites.isFavourite(h.songIds[0]), isFalse);
    expect(extras.sentStates.last.isFavourite, isFalse);
  });

  test('Shuffle on the notification uses the app shuffle: the current song stays, the rest reorder', () async {
    await playList();

    extras.tap(const ShuffleTapped());
    await settle();
    expect(h.session.isShuffleOn, isTrue);
    expect(h.queue.first, h.songIds[0]);
    expect(h.queue.toSet(), h.songIds.toSet());
    expect(extras.sentStates.last.isShuffleOn, isTrue);

    extras.tap(const ShuffleTapped());
    await settle();
    expect(h.session.isShuffleOn, isFalse);
    expect(h.queue, h.songIds);
    expect(extras.sentStates.last.isShuffleOn, isFalse);
  });

  test('sends light and dark widget colours with the theme setting', () async {
    await settle();
    final sent = extras.sentColours.last;
    expect(sent.light, hasLength(8));
    expect(sent.dark, hasLength(8));
    expect(sent.light, isNot(sent.dark));
    expect(sent.themeMode, 'SYSTEM');
  });
}
