import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/shell/app_shell.dart';
import 'package:music_player/app/shell/main_tab.dart';
import 'package:music_player/app/wiring/app_navigation.dart';
import 'package:music_player/app/wiring/feature_actions.dart';
import 'package:music_player/app/wiring/player_wiring.dart' as wiring;
import 'package:music_player/app/wiring/playing_playlist.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/navigation/list_place.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/core/shuffle/list_source.dart';
import 'package:music_player/core/shuffle/shuffle_choice.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/data/chords/own_progression.dart';
import 'package:music_player/data/chords/own_progressions_repository.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/key_value_settings.dart';
import 'package:music_player/data/settings/playback_session_store.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/library/library_providers.dart';
import 'package:music_player/features/library/progression_songs_page.dart';
import 'package:music_player/features/library/song_list_page.dart';
import 'package:music_player/features/music_map/page/music_map_route.dart';
import 'package:music_player/features/now_playing/now_playing_host.dart';
import 'package:music_player/features/now_playing/opening/now_playing_route.dart';
import 'package:music_player/features/player_bar/player_controller.dart';
import 'package:music_player/features/playlists/favourites_page.dart';
import 'package:music_player/features/playlists/playlist_page.dart';
import 'package:music_player/features/playlists/playlist_routes.dart';
import 'package:music_player/features/playlists/smart/smart_playlist_page.dart';
import 'package:music_player/features/queue/queue_host.dart';
import 'package:music_player/shared/progressions/open_progressions.dart';

import '../core/ui_test_kit.dart';
import '../data/chords/library_progressions_kit.dart' show realKnownProgressions;
import '../features/player_bar/player_test_kit.dart';

const _eveningSteps = [OwnStep(1), OwnStep(2), OwnStep(3), OwnStep(4)];

/// "Playing from" in Now playing opens the list's page: a playlist (user, 2026-12-19), and also an
/// album, artist, folder, label or mix (user, 2026-12-21), and a chord progression.
void main() {
  setUpAll(loadAppFonts);

  late PlayerHarness h;
  late InMemorySettingsStore settings;

  Future<void> startHarness({bool isAiOn = true}) async {
    settings = InMemorySettingsStore();
    h = await PlayerHarness.start(
      overrides: [
        ...wiring.playerOverrides(),
        ...featureActionOverrides(),
        aiEnabledProvider.overrideWithValue(isAiOn),
        sharedSettingsStoreProvider.overrideWithValue(settings),
        knownProgressionsProvider.overrideWithValue(realKnownProgressions),
      ],
    );
  }

  Future<int> newPlaylist(String name) =>
      h.container.read(playlistRepositoryProvider).createWithSongs(name, h.songIds.sublist(0, 3));

  Future<void> play(String name, ListSource source, {int? id, String? key}) => h.controller
      .playSongs(h.songIds.sublist(0, 3), listName: name, source: source, listId: id, listKey: key);

  Future<OwnProgression> newProgression(String name) =>
      h.container.read(ownProgressionsRepositoryProvider).add(name, _eveningSteps);

  group('which playlist plays', () {
    /// Keeps the providers alive, as the main shell and an open Now playing do.
    Future<void> follow({bool isAiOn = true}) async {
      await startHarness(isAiOn: isAiOn);
      addTearDown(h.dispose);
      h.container
        ..listen(playingPlaylistNameSyncProvider, (_, _) {})
        ..listen(nowPlayingSessionProvider, (_, _) {});
    }

    NowPlayingSession shown() => h.container.read(nowPlayingSessionProvider);

    test('a renamed playlist still opens, and its new name shows', () async {
      await follow();
      final id = await newPlaylist('Road trip');
      await play('Road trip', ListSource.playlist, id: id);
      await pumpEventQueue();
      expect(shown().canOpenList, isTrue);

      await h.container.read(playlistRepositoryProvider).rename(id, 'Long drive');
      await pumpEventQueue();

      expect(shown().listName, 'Long drive');
      expect(h.container.read(queueSessionProvider).listName, 'Long drive');
      expect(h.container.read(playingPlaylistProvider)?.place, (
        source: ListSource.playlist,
        id: id,
      ));
    });

    test('a deleted playlist does not open; after Undo it does again', () async {
      await follow();
      final playlists = h.container.read(playlistRepositoryProvider);
      final id = await newPlaylist('Road trip');
      await play('Road trip', ListSource.playlist, id: id);
      final deleted = await playlists.delete(id);
      // Another playlist with the old name is not the one that plays.
      final other = await newPlaylist('Road trip');
      await pumpEventQueue();
      expect(shown().canOpenList, isFalse);
      expect(shown().listName, 'Road trip');

      await playlists.delete(other);
      await playlists.restore(deleted!);
      await pumpEventQueue();
      expect(shown().canOpenList, isTrue);
    });

    test('a smart playlist opens, also shuffled, but not while the AI features are off', () async {
      for (final isAiOn in [true, false]) {
        await follow(isAiOn: isAiOn);
        final id = await h.container
            .read(smartPlaylistRepositoryProvider)
            .create('Quiet focus', const []);
        await h.controller.playShuffled(
          h.songIds,
          listName: 'Quiet focus',
          kind: ShuffleKind.random,
          source: ListSource.smartPlaylist,
          listId: id,
        );
        await pumpEventQueue();
        expect(shown().canOpenList, isAiOn);
      }
    });

    test('a song played from the rule builder opens the smart playlist once it is saved', () async {
      await follow();
      await play('Slow', ListSource.smartPlaylist);
      await pumpEventQueue();
      expect(shown().canOpenList, isFalse);

      final smart = h.container.read(smartPlaylistRepositoryProvider);
      final id = await smart.create('Slow', const []);
      await pumpEventQueue();
      expect(shown().canOpenList, isTrue);
      expect(h.container.read(playerControllerProvider).listId, id);
    });

    test('Favourites opens; an album or a search with a playlist’s name does not', () async {
      await follow();
      await newPlaylist('Road trip');
      await play('Favourites', ListSource.favourites);
      await pumpEventQueue();
      expect(shown().canOpenList, isTrue);
      for (final source in [ListSource.album, ListSource.search, ListSource.other]) {
        await play('Road trip', source);
        await pumpEventQueue();
        expect(shown().canOpenList, isFalse, reason: '$source');
      }
    });

    PlayingListPage? page() => h.container.read(playingListPageProvider);

    /// Listened to while it loads: a provider nobody listens to pauses.
    Future<LibraryGroups> groups() =>
        h.container.listen(libraryGroupsProvider.future, (_, _) {}).read();

    test(
      'an album, artist or folder opens its page in Library; lists without a page do not',
      () async {
        await follow();
        final folder = (await groups()).folders.first.name;
        for (final (source, name) in [
          (ListSource.album, 'Album 0'),
          (ListSource.artist, 'Made-up Band'),
          (ListSource.folder, folder),
        ]) {
          await play(name, source);
          await pumpEventQueue();
          expect(shown().canOpenList, isTrue, reason: '$source');
          expect(page()!.tab, MainTab.library);
          expect(page()!.place, ListPlace(source, name));
          expect(page()!.route().settings.arguments, ListPlace(source, name));
        }
        await play('Album 9', ListSource.album);
        await pumpEventQueue();
        expect(shown().canOpenList, isFalse, reason: 'no such album');
        for (final source in [
          ListSource.library,
          ListSource.search,
          ListSource.mostPlayed,
          ListSource.recentlyPlayed,
          ListSource.other,
        ]) {
          await play('Album 0', source);
          await pumpEventQueue();
          expect(shown().canOpenList, isFalse, reason: '$source');
        }
      },
    );

    test(
      'a label opens in Library and a mix on Home, but not while the AI features are off',
      () async {
        for (final isAiOn in [true, false]) {
          await follow(isAiOn: isAiOn);
          await play('K-pop', ListSource.style, key: 'Pop---K-pop');
          await pumpEventQueue();
          expect(shown().canOpenList, isAiOn);
          if (isAiOn) {
            expect(page()!.tab, MainTab.library);
            expect(page()!.place, const ListPlace(ListSource.style, 'Pop---K-pop'));
          }
          await play('Calm · Made-up Band', ListSource.mix, id: 2);
          await pumpEventQueue();
          expect(shown().canOpenList, isAiOn);
          if (isAiOn) {
            expect(page()!.tab, MainTab.home);
            expect(page()!.place, const ListPlace(ListSource.mix, 2));
          }
        }
        // Saved before labels and mixes were kept: which one is not known.
        await play('Happy', ListSource.mood);
        await play('Calm', ListSource.mix);
        await pumpEventQueue();
        expect(shown().canOpenList, isFalse);
      },
    );

    test('a chord progression opens in Library, also while the AI features are off', () async {
      for (final isAiOn in [true, false]) {
        await follow(isAiOn: isAiOn);
        await play('Axis progression', ListSource.progression, key: 'axis');
        await pumpEventQueue();
        expect(shown().canOpenList, isTrue, reason: 'AI on: $isAiOn');
        expect(shown().listName, 'Axis progression');
        const place = ListPlace(ListSource.progression, 'axis');
        expect(page()!.tab, MainTab.library);
        expect(page()!.place, place);
        expect(page()!.route().settings.arguments, place);
      }
    });

    test('a chord progression that this version does not know does not open', () async {
      await follow();
      for (final id in ['fromALaterVersion', null]) {
        await play('Axis progression', ListSource.progression, key: id);
        await pumpEventQueue();
        expect(shown().canOpenList, isFalse, reason: '$id');
        expect(shown().listName, 'Axis progression');
      }
    });

    test('a neighbourhood of the music map opens the map on Home, with the AI features', () async {
      for (final isAiOn in [true, false]) {
        await follow(isAiOn: isAiOn);
        await play('Music map · Heavy metal', ListSource.mapKind, key: 'Rock---Heavy Metal');
        await pumpEventQueue();
        expect(shown().listName, 'Music map · Heavy metal');
        expect(shown().canOpenList, isAiOn);
        expect(page()?.tab, isAiOn ? MainTab.home : null);
        expect(page()?.route().settings.arguments, isAiOn ? musicMapPlace : null);
      }
    });

    test('a walk over the music map opens the map on Home, with the AI features', () async {
      for (final isAiOn in [true, false]) {
        await follow(isAiOn: isAiOn);
        await play('Your walk on the map', ListSource.mapWalk, key: 'Pop---J-pop|Jazz');
        await pumpEventQueue();
        expect(shown().canOpenList, isAiOn);
        expect(page()?.tab, isAiOn ? MainTab.home : null);
        expect(page()?.route().settings.arguments, isAiOn ? musicMapPlace : null);
      }
    });

    test('an unknown neighbourhood and an unknown walk show their names but do not open', () async {
      await follow();
      for (final (name, source, key) in [
        ('Music map · Polka', ListSource.mapKind, 'polkaTown'),
        ('Music map', ListSource.mapKind, null),
        ('Your walk on the map', ListSource.mapWalk, 'polkaTown|Pop'),
      ]) {
        await play(name, source, key: key);
        await pumpEventQueue();
        expect(shown().listName, name);
        expect(shown().canOpenList, isFalse, reason: name);
      }
    });

    test('a renamed chord progression still opens, and its new name shows', () async {
      await follow();
      final evening = await newProgression('Slow evening');
      await play('Slow evening', ListSource.progression, key: evening.id);
      await pumpEventQueue();

      await h.container
          .read(ownProgressionsRepositoryProvider)
          .change(evening, 'Late evening', _eveningSteps);
      await pumpEventQueue();

      expect(shown().listName, 'Late evening');
      expect(h.container.read(queueSessionProvider).listName, 'Late evening');
      expect(shown().canOpenList, isTrue);
      expect(page()!.place, ListPlace(ListSource.progression, evening.id));
    });

    test('a new name of a chord progression is not for the list that plays by now', () async {
      await follow();
      final evening = await newProgression('Slow evening');
      for (final (source, key) in [
        (ListSource.progression, 'axis'),
        (ListSource.mood, evening.id),
      ]) {
        await play('Another list', source, key: key);
        h.controller.followProgression(evening.id, listName: 'Late evening');
        expect(h.container.read(playerControllerProvider).listName, 'Another list');
      }
    });

    test('a deleted chord progression does not open; after Undo it does again', () async {
      await follow();
      final own = h.container.read(ownProgressionsRepositoryProvider);
      final evening = await newProgression('Slow evening');
      await play('Slow evening', ListSource.progression, key: evening.id);
      await pumpEventQueue();
      expect(shown().canOpenList, isTrue);

      await own.delete(evening);
      await pumpEventQueue();
      expect(shown().canOpenList, isFalse);
      expect(shown().listName, 'Slow evening');

      await own.putBack(evening);
      await pumpEventQueue();
      expect(shown().canOpenList, isTrue);
    });

    /// The session a fresh app puts back from the settings file.
    Future<ProviderContainer> restart() async {
      final restarted = ProviderContainer(
        overrides: [
          ...playerOverrides(h.db, h.player),
          ...wiring.playerOverrides(),
          aiEnabledProvider.overrideWithValue(true),
          sharedSettingsStoreProvider.overrideWithValue(settings),
          knownProgressionsProvider.overrideWithValue(realKnownProgressions),
        ],
      );
      addTearDown(restarted.dispose);
      restarted
        ..listen(playingPlaylistNameSyncProvider, (_, _) {})
        ..listen(nowPlayingSessionProvider, (_, _) {});
      await pumpEventQueue();
      return restarted;
    }

    test('the playlist is known after a restart, also when it was renamed meanwhile', () async {
      await startHarness();
      addTearDown(h.dispose);
      final id = await newPlaylist('Road trip');
      await play('Road trip', ListSource.playlist, id: id);
      await h.container.read(playlistRepositoryProvider).rename(id, 'Long drive');
      await pumpEventQueue();

      final session = (await restart()).read(nowPlayingSessionProvider);
      expect(session.canOpenList, isTrue);
      expect(session.listName, 'Long drive');
    });

    test('a label is known after a restart', () async {
      await startHarness();
      addTearDown(h.dispose);
      await play('Happy', ListSource.mood, key: 'happy');
      await pumpEventQueue();
      final restarted = await restart();
      expect(restarted.read(playerControllerProvider).listKey, 'happy');
      expect(restarted.read(nowPlayingSessionProvider).canOpenList, isTrue);
    });

    test('a chord progression is known after a restart, also when it was renamed', () async {
      await startHarness();
      addTearDown(h.dispose);
      final evening = await newProgression('Slow evening');
      await play('Slow evening', ListSource.progression, key: evening.id);
      await h.container
          .read(ownProgressionsRepositoryProvider)
          .change(evening, 'Late evening', _eveningSteps);
      await pumpEventQueue();

      final restarted = await restart();
      expect(restarted.read(playerControllerProvider).listKey, evening.id);
      final session = restarted.read(nowPlayingSessionProvider);
      expect(session.canOpenList, isTrue);
      expect(session.listName, 'Late evening');
    });

    test('a session saved before ids were kept finds its playlist by name', () async {
      await startHarness();
      addTearDown(h.dispose);
      final id = await newPlaylist('Road trip');
      await play('Road trip', ListSource.playlist);
      await pumpEventQueue();
      final saved = await KeyValueSettings(settings).read(PlaybackSessionStore.sessionKey);
      expect((saved! as Map).containsKey('listId'), isFalse);

      final restarted = await restart();
      expect(restarted.read(nowPlayingSessionProvider).canOpenList, isTrue);
      // From here on the id is known, so a rename does not lose it.
      expect(restarted.read(playerControllerProvider).listId, id);
    });
  });

  group('a tap on the name', () {
    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 300));
      }
    }

    NavigatorState root() => h.container.read(rootNavigatorKeyProvider).currentState!;
    NavigatorState tab(MainTab tab) =>
        h.container.read(tabNavigatorKeysProvider)[tab]!.currentState!;

    Future<void> openApp(WidgetTester tester) async {
      usePhoneWindow(tester);
      await tester.runAsync(startHarness);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: h.container,
          child: MaterialApp(
            navigatorKey: h.container.read(rootNavigatorKeyProvider),
            theme: buildAppTheme(AppThemeChoice.system, Brightness.light),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: AppShell(
              tabRouteBuilder: (settings, {required tab, required rootScrollController}) =>
                  MaterialPageRoute<void>(
                    settings: settings,
                    builder: (_) => Scaffold(body: Center(child: Text('root of ${tab.name}'))),
                  ),
            ),
          ),
        ),
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        await tester.runAsync(h.dispose);
      });
    }

    Future<void> openPlayerAndTap(WidgetTester tester) async {
      root().push(
        NowPlayingRoute(
          builder: (_) => Scaffold(
            body: Consumer(
              builder: (context, ref, _) => TextButton(
                onPressed: ref.watch(nowPlayingSessionProvider).canOpenList
                    ? () => ref.read(nowPlayingHostProvider).openPlayingList(context)
                    : null,
                child: const Text('the playlist name'),
              ),
            ),
          ),
        ),
      );
      await settle(tester);
      await tester.tap(find.text('the playlist name'));
      await settle(tester);
      expect(find.text('the playlist name'), findsNothing, reason: 'the player closed');
    }

    testWidgets('opens the playlist in the Playlists tab; Back goes to Playlists', (tester) async {
      await openApp(tester);
      final id = (await tester.runAsync(() => newPlaylist('Road trip')))!;
      await tester.runAsync(() => play('Road trip', ListSource.playlist, id: id));
      await openPlayerAndTap(tester);

      expect(find.byType(PlaylistPage).hitTestable(), findsOneWidget);
      expect(h.container.read(currentTabProvider), MainTab.playlists);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.byType(PlaylistPage), findsNothing);
      expect(find.text('root of playlists').hitTestable(), findsOneWidget);
    });

    testWidgets('opens an album in the Library tab; Back goes to Library', (tester) async {
      await openApp(tester);
      await tester.runAsync(
        () => h.container.listen(libraryGroupsProvider.future, (_, _) {}).read(),
      );
      await tester.runAsync(() => play('Album 1', ListSource.album));
      await openPlayerAndTap(tester);

      expect(find.byType(SongListPage).hitTestable(), findsOneWidget);
      expect(tester.widget<SongListPage>(find.byType(SongListPage)).title, 'Album 1');
      expect(h.container.read(currentTabProvider), MainTab.library);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.text('root of library').hitTestable(), findsOneWidget);
    });

    testWidgets('opens a chord progression in the Library tab; Back goes to Library', (
      tester,
    ) async {
      await openApp(tester);
      await tester.runAsync(() => play('Axis progression', ListSource.progression, key: 'axis'));
      await openPlayerAndTap(tester);

      final page = find.byType(ProgressionSongsPage);
      expect(page.hitTestable(), findsOneWidget);
      expect(tester.widget<ProgressionSongsPage>(page).id, 'axis');
      expect(Navigator.of(tester.element(page)), tab(MainTab.library));
      expect(h.container.read(currentTabProvider), MainTab.library);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(page, findsNothing);
      expect(find.text('root of library').hitTestable(), findsOneWidget);
    });

    testWidgets('only closes the player when that page is already under it', (tester) async {
      await openApp(tester);
      final id = (await tester.runAsync(() => newPlaylist('Road trip')))!;
      await tester.runAsync(() => play('Road trip', ListSource.playlist, id: id));
      // Opened from Home, as from Search there.
      openPlaylistPage(tester.element(find.text('root of home')), id);
      await settle(tester);
      await openPlayerAndTap(tester);

      expect(find.byType(PlaylistPage, skipOffstage: false), findsOneWidget);
      expect(h.container.read(currentTabProvider), MainTab.home);
      expect(tab(MainTab.playlists).canPop(), isFalse);
    });

    testWidgets('another playlist’s page makes room for it', (tester) async {
      await openApp(tester);
      final other = (await tester.runAsync(() => newPlaylist('Long drive')))!;
      h.container.read(currentTabProvider.notifier).select(MainTab.playlists);
      await settle(tester);
      openPlaylistPage(tester.element(find.text('root of playlists')), other);
      await tester.runAsync(() => play('Favourites', ListSource.favourites));
      await settle(tester);
      await openPlayerAndTap(tester);

      expect(find.byType(FavouritesPage).hitTestable(), findsOneWidget);
      expect(find.byType(PlaylistPage, skipOffstage: false), findsNothing);
    });

    testWidgets('a page the player was opened over closes too, but not one with unsaved changes', (
      tester,
    ) async {
      await openApp(tester);
      final id = (await tester.runAsync(
        () => h.container.read(smartPlaylistRepositoryProvider).create('Quiet focus', const []),
      ))!;
      await tester.runAsync(() => play('Quiet focus', ListSource.smartPlaylist, id: id));

      for (final hasChanges in [false, true]) {
        root().push(
          MaterialPageRoute<void>(
            builder: (_) => PopScope(
              canPop: !hasChanges,
              child: const Scaffold(body: Text('an editor')),
            ),
          ),
        );
        await settle(tester);
        await openPlayerAndTap(tester);
        expect(find.text('an editor'), hasChanges ? findsOneWidget : findsNothing);
        expect(find.byType(SmartPlaylistPage, skipOffstage: false), findsOneWidget);
      }
    });

    testWidgets('a card of a chord progression opens its songs over the tabs', (tester) async {
      await openApp(tester);
      final home = tester.element(find.text('root of home'));
      h.container.read(openProgressionSongsProvider)!(home, 'axis');
      await settle(tester);

      final page = find.byType(ProgressionSongsPage);
      expect(tester.widget<ProgressionSongsPage>(page).id, 'axis');
      expect(Navigator.of(tester.element(page)), root());
      expect(
        ModalRoute.of(tester.element(page))!.settings.arguments,
        const ListPlace(ListSource.progression, 'axis'),
      );
    });
  });
}
