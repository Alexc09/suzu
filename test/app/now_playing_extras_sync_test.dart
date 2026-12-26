import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart' show Brightness;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/cover_hue_sync.dart';
import 'package:music_player/app/wiring/now_playing_extras_sync.dart';
import 'package:music_player/app/wiring/shuffle_wiring.dart';
import 'package:music_player/core/shuffle/shuffle_choice.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/core/theme/cover_hue.dart';
import 'package:music_player/core/theme/pastel_palettes.dart';
import 'package:music_player/core/widgets/song_cover.dart';
import 'package:music_player/features/settings/app_settings_view_model.dart';
import 'package:music_player/app/theme_settings.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_now_playing_extras_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/now_playing_extras_service.dart';

import '../data/full_phone.dart';
import '../features/player_bar/player_test_kit.dart';

void main() {
  // Shuffle looks for the app's navigator to show its snackbar.
  TestWidgetsFlutterBinding.ensureInitialized();
  late PlayerHarness h;
  late FakeNowPlayingExtrasService extras;
  late FullPhone phone;

  setUp(() async {
    phone = FullPhone();
    extras = FakeNowPlayingExtrasService();
    h = await PlayerHarness.start(
      songCount: 6,
      overrides: [nowPlayingExtrasServiceProvider.overrideWithValue(extras)],
      database: phone.database,
    );
    h.container.read(nowPlayingExtrasSyncProvider);
  });

  tearDown(() => h.dispose());

  Future<void> settle() => pumpEventQueue();

  /// Shuffle by similarity is worked out in a real isolate, which takes a moment.
  Future<void> waitFor(bool Function() isDone) async {
    final watch = Stopwatch()..start();
    while (!isDone() && watch.elapsed < const Duration(seconds: 10)) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(isDone(), isTrue);
  }

  Future<void> playList() async {
    await h.controller.playSongs(h.songIds, listName: 'Made-up list');
    await settle();
  }

  test('sends the song playing now with its heart and the shuffle state', () async {
    await settle();
    expect(extras.sentStates.last, (
      songId: null,
      isFavourite: false,
      shuffle: ShuffleKind.off,
      shuffleAfterTap: ShuffleKind.random,
    ));

    await playList();
    expect(extras.sentStates.last, (
      songId: h.songIds[0],
      isFavourite: false,
      shuffle: ShuffleKind.off,
      shuffleAfterTap: ShuffleKind.random,
    ));

    await h.container.read(favouritesRepositoryProvider).addFavourite(h.songIds[0]);
    await settle();
    expect(extras.sentStates.last, (
      songId: h.songIds[0],
      isFavourite: true,
      shuffle: ShuffleKind.off,
      shuffleAfterTap: ShuffleKind.random,
    ));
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

  test('Like on the notification of a full phone leaves the heart as it was', () async {
    await playList();
    phone.isFull = true;
    extras.tap(LikeTapped(h.songIds[0]));
    // An error nobody handles would fail this test.
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await settle();
    expect(extras.sentStates.last.isFavourite, isFalse);

    phone.isFull = false;
    extras.tap(LikeTapped(h.songIds[0]));
    await settle();
    expect(extras.sentStates.last.isFavourite, isTrue);
  });

  (ShuffleKind, ShuffleKind) sentShuffle() =>
      (extras.sentStates.last.shuffle, extras.sentStates.last.shuffleAfterTap);

  test('Shuffle on the notification: Shuffle, Shuffle by similarity, off', () async {
    await seedClusterEmbeddings(h, clusterCount: 2);
    await playList();

    extras.tap(const ShuffleTapped());
    await waitFor(() => extras.sentStates.last.shuffle == ShuffleKind.random);
    expect(h.session.shuffleKind, ShuffleKind.random);
    expect(h.queue.first, h.songIds[0]);
    expect(h.queue.toSet(), h.songIds.toSet());
    expect(sentShuffle(), (ShuffleKind.random, ShuffleKind.similarity));

    extras.tap(const ShuffleTapped());
    await waitFor(() => extras.sentStates.last.shuffle == ShuffleKind.similarity);
    expect(h.session.shuffleKind, ShuffleKind.similarity);
    expect(sentShuffle(), (ShuffleKind.similarity, ShuffleKind.off));

    extras.tap(const ShuffleTapped());
    await waitFor(() => extras.sentStates.last.shuffle == ShuffleKind.off);
    expect(h.queue, h.songIds);
    expect(sentShuffle(), (ShuffleKind.off, ShuffleKind.random));
  });

  test(
    'the notification and Now playing show the new shuffle before the queue is reordered',
    () async {
      late HeldQueuePlayer player;
      // Its own notification, apart from the one the other harness listens to.
      final notification = FakeNowPlayingExtrasService();
      final held = await PlayerHarness.start(
        songCount: 6,
        player: (timers) => player = HeldQueuePlayer(periodicTimer: timers),
        overrides: [nowPlayingExtrasServiceProvider.overrideWithValue(notification)],
      );
      addTearDown(held.dispose);
      held.container.read(nowPlayingExtrasSyncProvider);
      await held.controller.playSongs(held.songIds, listName: 'Made-up list');
      await settle();

      player.hold = Completer<void>();
      notification.tap(const ShuffleTapped());
      await settle();
      expect(held.session.shuffleKind, ShuffleKind.random);
      expect(notification.sentStates.last.shuffle, ShuffleKind.random);
      expect(held.queue, held.songIds, reason: 'the reorder is still held back');

      player.hold!.complete();
      await settle();
      expect(held.queue, isNot(held.songIds));
      expect(held.queue.toSet(), held.songIds.toSet());
    },
  );

  test('without analysed songs the notification goes from Shuffle to off', () async {
    await playList();
    extras.tap(const ShuffleTapped());
    await waitFor(() => extras.sentStates.last.shuffle == ShuffleKind.random);
    expect(sentShuffle(), (ShuffleKind.random, ShuffleKind.off));

    extras.tap(const ShuffleTapped());
    await waitFor(() => extras.sentStates.last.shuffle == ShuffleKind.off);
    expect(h.session.shuffleKind, ShuffleKind.off);
    expect(h.queue, h.songIds);
  });

  test('taps of Now playing\'s button show on the notification, with the same next step', () async {
    await seedClusterEmbeddings(h, clusterCount: 2);
    await playList();
    final flow = h.container.read(shuffleFlowProvider);

    await flow.tapShuffle();
    await waitFor(() => extras.sentStates.last.shuffle == ShuffleKind.random);
    expect(sentShuffle(), (ShuffleKind.random, ShuffleKind.similarity));

    await flow.tapShuffle();
    await waitFor(() => extras.sentStates.last.shuffle == ShuffleKind.similarity);
    expect(sentShuffle(), (ShuffleKind.similarity, ShuffleKind.off));

    // The notification goes on from there, to off.
    extras.tap(const ShuffleTapped());
    await waitFor(() => extras.sentStates.last.shuffle == ShuffleKind.off);
    expect(h.session.shuffleKind, ShuffleKind.off);
  });

  test('two quick taps are two steps', () async {
    await seedClusterEmbeddings(h, clusterCount: 2);
    await playList();
    extras
      ..tap(const ShuffleTapped())
      ..tap(const ShuffleTapped());
    await waitFor(() => extras.sentStates.last.shuffle == ShuffleKind.similarity);
  });

  test('sends light and dark widget colours with the theme setting', () async {
    await settle();
    final sent = extras.sentColours.last;
    expect(sent.light, hasLength(8));
    expect(sent.dark, hasLength(8));
    expect(sent.light, isNot(sent.dark));
    expect(sent.themeMode, 'LIGHT');
  });

  test('widget colours follow the theme, and the song only while the switch is on', () async {
    // The app's root widget watches the theme.
    h.container.listen(themeSettingsProvider, (_, _) {});
    final settings = h.container.read(appSettingsProvider.notifier);
    final theme = h.container.read(themeSettingsProvider.notifier);
    await settings.setTheme(AppThemeChoice.candy);
    await settings.setColoursFollowSong(false);
    await settle();
    final own = extras.sentColours.last;
    expect(own.themeMode, 'LIGHT');
    expect(own.light.first, PastelPalettes.candy.surfaceContainer.toARGB32());
    expect(own.light[3], PastelPalettes.candy.primary.toARGB32());

    theme.setCoverHue(150);
    await settle();
    expect(extras.sentColours.last.light, own.light);

    await settings.setColoursFollowSong(true);
    await settle();
    final following = extras.sentColours.last;
    expect(following.light.first, own.light.first);
    expect(following.light[3], isNot(own.light[3]));
  });

  group('a new app screen with a song in the player', () {
    late Completer<Uint8List?> cover;
    late _LateConnectedPlayer player;
    late FakeNowPlayingExtrasService widgets;
    late PlayerHarness app;

    /// As the main shell starts it, before the app is connected to the playback service.
    Future<void> open({bool hasSong = true, bool isRestored = false, int? songId}) async {
      cover = Completer();
      widgets = FakeNowPlayingExtrasService();
      app = await PlayerHarness.start(
        songCount: 3,
        library: _HeldCover(cover),
        player: (timers) => player = _LateConnectedPlayer(periodicTimer: timers),
        overrides: [
          nowPlayingExtrasServiceProvider.overrideWithValue(widgets),
          // The "cover" bytes already are the pixels.
          coverPixelsProvider.overrideWithValue((cover) async => cover),
        ],
      );
      addTearDown(app.dispose);
      final items = [
        for (final id in songId == null ? app.songIds : [songId])
          QueueItem(
            songId: id,
            mediaStoreId: 1,
            uri: 'content://made-up/1',
            title: 'Made-up',
            artist: 'Made-up',
            album: 'Made-up',
            durationMs: 200000,
          ),
      ];
      if (isRestored) {
        player.savedQueue = (items: items, index: 0, positionMs: 0, repeatMode: RepeatMode.off);
      } else if (hasSong) {
        await player.setQueue(items);
      }
      app.container.read(nowPlayingExtrasSyncProvider);
      app.container.listen(themeSettingsProvider, (_, _) {});
      await settle();
    }

    Future<void> connect() async {
      player.connection.complete();
      await settle();
    }

    int primaryOf(AppThemeChoice theme, {double? hue}) =>
        buildAppTheme(theme, Brightness.light, coverHue: hue).colorScheme.primary.toARGB32();

    List<int> sentPrimaries() => [for (final colours in widgets.sentColours) colours.light[3]];

    Uint8List pixels(List<int> rgba) => Uint8List.fromList([for (var i = 0; i < 20; i++) ...rgba]);

    for (final isRestored in [false, true]) {
      test('the widgets keep their colours until the song\'s are known '
          '(${isRestored ? 'the last queue comes back' : 'the song plays on'})', () async {
        await open(isRestored: isRestored);
        expect(widgets.sentColours, isEmpty);
        await connect();
        expect(player.state.currentSongId, app.songIds.first);
        expect(widgets.sentColours, isEmpty);

        final red = pixels([255, 0, 0, 255]);
        cover.complete(red);
        await settle();
        expect(sentPrimaries(), [primaryOf(AppThemeChoice.light, hue: dominantHueOfRgba(red))]);
      });
    }

    test('without a song the theme\'s own colours are sent', () async {
      await open(hasSong: false);
      await connect();
      expect(sentPrimaries(), [primaryOf(AppThemeChoice.light)]);
    });

    test('a cover without colour sends the theme\'s own', () async {
      await open();
      await connect();
      cover.complete(pixels([120, 120, 120, 255]));
      await settle();
      expect(sentPrimaries(), [primaryOf(AppThemeChoice.light)]);
    });

    test('a cover that can\'t be loaded sends the default cover\'s colours', () async {
      await open();
      await connect();
      cover.completeError(StateError('unreadable'));
      await settle();
      final hue = defaultCoverHue('${app.songIds.first}');
      expect(sentPrimaries(), [primaryOf(AppThemeChoice.light, hue: hue)]);
    });

    test('a song that the library does not have sends the theme\'s own', () async {
      await open(songId: 999);
      await connect();
      expect(sentPrimaries(), [primaryOf(AppThemeChoice.light)]);
    });

    test('the colours come with their song, how the theme follows a song, and its own', () async {
      await open();
      await connect();
      cover.complete(pixels([255, 0, 0, 255]));
      await settle();
      final sent = widgets.sentColours.single;
      expect(sent.songId, app.songIds.first);
      expect(sent.songStyle, WidgetSongStyle.tonal);
      expect(sent.ownLight[3], primaryOf(AppThemeChoice.light));
      expect(sent.light, isNot(sent.ownLight));

      // The next song has the same cover, so the theme does not change.
      await player.skipToNext();
      await settle();
      expect(widgets.sentColours.last.songId, app.songIds[1]);
      expect(widgets.sentColours.last.light, sent.light);
    });

    test('the switch is told to the widgets also when the cover has no colour', () async {
      await open();
      await connect();
      cover.complete(pixels([120, 120, 120, 255]));
      await settle();
      expect(widgets.sentColours.last.songStyle, WidgetSongStyle.tonal);
      await app.container.read(appSettingsProvider.notifier).setColoursFollowSong(false);
      await settle();
      expect(widgets.sentColours.last.songStyle, WidgetSongStyle.none);
      expect(widgets.sentColours.last.songId, isNull);
    });

    test('with "Colours follow the song" off nothing is waited for', () async {
      await open();
      await app.container.read(appSettingsProvider.notifier).setColoursFollowSong(false);
      await settle();
      expect(sentPrimaries(), [primaryOf(AppThemeChoice.light)]);
    });

    test('a theme picked meanwhile is sent with the song\'s colour', () async {
      await open();
      await connect();
      await app.container.read(appSettingsProvider.notifier).setTheme(AppThemeChoice.dark);
      await settle();
      final red = pixels([255, 0, 0, 255]);
      cover.complete(red);
      await settle();
      expect(sentPrimaries(), [primaryOf(AppThemeChoice.dark, hue: dominantHueOfRgba(red))]);
      expect(widgets.sentColours.single.themeMode, 'DARK');
    });
  });
}

/// As on the phone: the app knows of no song until it is connected to the playback service.
class _LateConnectedPlayer extends FakePlayerService {
  _LateConnectedPlayer({super.periodicTimer});

  final connection = Completer<void>();

  @override
  PlayerState get state => connection.isCompleted ? super.state : PlayerState.empty;

  @override
  Future<PlayerState> getState() async {
    await connection.future;
    return super.getState();
  }
}

/// A cover that loads when the test says so.
class _HeldCover extends FakeLibraryService {
  _HeldCover(this._cover) : super(isPermissionGranted: true);

  final Completer<Uint8List?> _cover;

  @override
  Future<Uint8List?> loadArtwork(int mediaStoreId, int sizePx) => _cover.future;
}
