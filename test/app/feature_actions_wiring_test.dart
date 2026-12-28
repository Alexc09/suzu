import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/shell/main_tab.dart';
import 'package:music_player/app/theme_settings.dart';
import 'package:music_player/app/wiring/app_navigation.dart';
import 'package:music_player/app/wiring/feature_actions.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/data/smart_playlist_providers.dart';
import 'package:music_player/features/desk/desk_view_model.dart';
import 'package:music_player/features/home/home_library_links.dart';
import 'package:music_player/features/library/library_page.dart';
import 'package:music_player/features/mixes/mixes_view_model.dart';
import 'package:music_player/features/now_playing/now_playing_menu_seams.dart';
import 'package:music_player/features/now_playing/song_info_seams.dart';
import 'package:music_player/features/playlists/playlists_actions.dart';
import 'package:music_player/features/search/search_actions.dart';

/// The seams the app fills in (lib/app/wiring/feature_actions.dart) are all wired: a seam left
/// at its default hides a button or throws, so each one is checked here.
void main() {
  ProviderContainer containerOf() {
    final container = ProviderContainer(overrides: featureActionOverrides());
    addTearDown(container.dispose);
    return container;
  }

  testWidgets("Home's Folders tile shows Library › Folders", (tester) async {
    final container = containerOf();
    late BuildContext context;
    await tester.pumpWidget(
      Builder(
        builder: (c) {
          context = c;
          return const SizedBox();
        },
      ),
    );

    container.read(currentTabProvider.notifier).select(MainTab.home);
    container.read(homeLibraryLinksProvider).openFolders(context);

    expect(container.read(currentTabProvider), MainTab.library);
    expect(container.read(libraryTabRequestProvider), LibraryTab.folders);
  });

  test('Home links, Song info, Now playing and Search seams are all filled in', () {
    final container = containerOf();

    expect(container.read(homeLibraryLinksProvider), isNot(isA<UnwiredHomeLibraryLinks>()));
    final info = container.read(songInfoSeamsProvider);
    expect(info.undoTagFix, isNotNull);
    final menu = container.read(nowPlayingMenuSeamsProvider);
    expect(menu.openTagEditor, isNotNull);
    expect(menu.openAddToPlaylist, isNotNull);
    expect(menu.openDesk, isNotNull);
    final search = container.read(searchActionsProvider);
    expect(search.loadSoundMixes, isNotNull);
    expect(search.onOpenSoundMix, isNotNull);
    expect(search.loadSmartPlaylists, isNotNull);
    expect(search.onOpenSmartPlaylist, isNotNull);
    expect(container.read(playlistsActionsProvider).onExportSmartPlaylist, isNotNull);
  });

  test('the desk page gets the hue of the playing song’s cover', () {
    final container = containerOf();
    expect(container.read(deskCoverHueProvider), isNull);
    container.read(themeSettingsProvider.notifier).setCoverHue(120);
    expect(container.read(deskCoverHueProvider), 120);
  });

  test('Search lists the smart playlists with their song counts', () async {
    final now = DateTime(2026, 12, 6);
    final playlist = SmartPlaylist(
      id: 4,
      name: 'Quiet focus',
      rules: const [],
      createdAt: now,
      updatedAt: now,
    );
    var loads = 0;
    final container = ProviderContainer(
      overrides: [
        ...featureActionOverrides(),
        smartPlaylistSongsProvider.overrideWith((ref) async {
          // The songs change during the first load, so it starts again.
          if (loads++ == 0) Timer(const Duration(milliseconds: 5), ref.invalidateSelf);
          await Future<void>.delayed(const Duration(milliseconds: 20));
          return [
            SmartPlaylistSongs(playlist: playlist, songIds: const [1, 2, 3]),
          ];
        }),
      ],
    );
    addTearDown(container.dispose);

    final entries = await container
        .read(searchActionsProvider)
        .loadSmartPlaylists!()
        .timeout(const Duration(seconds: 5));

    expect(entries, [const SearchListEntry(id: '4', name: 'Quiet focus', songCount: 3)]);
  });

  test('Search leaves out smart playlists with AI rules while the AI features are off', () async {
    final now = DateTime(2026, 12, 6);
    SmartPlaylistSongs smart(int id, String name, SmartRule rule) => SmartPlaylistSongs(
      playlist: SmartPlaylist(id: id, name: name, rules: [rule], createdAt: now, updatedAt: now),
      songIds: const [1],
    );
    final container = ProviderContainer(
      overrides: [
        ...featureActionOverrides(),
        aiEnabledProvider.overrideWithValue(false),
        smartPlaylistSongsProvider.overrideWith(
          (ref) async => [
            smart(
              4,
              'Rated',
              const SmartRule(field: SmartField.rating, op: SmartOp.isAny, values: ['rated']),
            ),
            smart(
              5,
              'Relaxed',
              const SmartRule(field: SmartField.mood, op: SmartOp.isAny, values: ['relaxed']),
            ),
          ],
        ),
      ],
    );
    addTearDown(container.dispose);

    expect(await container.read(searchActionsProvider).loadSmartPlaylists!(), [
      const SearchListEntry(id: '4', name: 'Rated', songCount: 1),
    ]);
  });

  testWidgets('Search lists the sound mixes by their full titles while the mixes load (A06)', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [...featureActionOverrides(), mixesViewModelProvider.overrideWith(_SlowMixes.new)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          navigatorKey: container.read(rootNavigatorKeyProvider),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const SizedBox(),
        ),
      ),
    );

    final entries = await tester.runAsync(container.read(searchActionsProvider).loadSoundMixes!);

    expect(entries, [const SearchListEntry(id: '2', name: 'Calm · Moon Pool', songCount: 1)]);
  });
}

/// Mixes that take a moment to work out, as the real ones do (k-means over every song).
class _SlowMixes extends MixesViewModel {
  @override
  Future<MixesState> build() async {
    await Future<void>.delayed(const Duration(milliseconds: 20));
    // The real build reads more after each wait; a Ref freed meanwhile throws here.
    ref.read(rootNavigatorKeyProvider);
    return const MixesState(
      groupedSongCount: 1,
      onHome: [
        MixView(
          mixIndex: 2,
          mood: MixMood.calm,
          names: ['Moon Pool'],
          songIds: [7],
          singingCount: 0,
          exampleSongs: [],
          styleGuesses: [],
          languageGuesses: [],
          isOnHome: true,
        ),
      ],
      others: [],
    );
  }
}
