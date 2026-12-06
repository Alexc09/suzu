import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/shell/main_tab.dart';
import 'package:music_player/app/wiring/app_navigation.dart';
import 'package:music_player/app/wiring/feature_actions.dart';
import 'package:music_player/data/logic/smart_rules.dart';
import 'package:music_player/data/smart_playlist_providers.dart';
import 'package:music_player/features/home/home_library_links.dart';
import 'package:music_player/features/library/library_page.dart';
import 'package:music_player/features/now_playing/now_playing_add.dart';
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
    expect(info.editTags, isNotNull);
    final menu = container.read(nowPlayingMenuSeamsProvider);
    expect(menu.openTagEditor, isNotNull);
    expect(menu.openAddToPlaylist, isNotNull);
    final search = container.read(searchActionsProvider);
    expect(search.loadSoundMixes, isNotNull);
    expect(search.onOpenSoundMix, isNotNull);
    expect(search.loadSmartPlaylists, isNotNull);
    expect(search.onOpenSmartPlaylist, isNotNull);
    expect(container.read(playlistsActionsProvider).onExportSmartPlaylist, isNotNull);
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
    final container = ProviderContainer(
      overrides: [
        ...featureActionOverrides(),
        smartPlaylistSongsProvider.overrideWith(
          (ref) async => [
            SmartPlaylistSongs(playlist: playlist, songIds: const [1, 2, 3], isSoFar: false),
          ],
        ),
      ],
    );
    addTearDown(container.dispose);

    final entries = await container.read(searchActionsProvider).loadSmartPlaylists!();

    expect(entries, [const SearchListEntry(id: '4', name: 'Quiet focus', songCount: 3)]);
  });
}
