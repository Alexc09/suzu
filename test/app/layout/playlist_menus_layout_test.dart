import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/widgets/app_menu.dart';
import 'package:music_player/core/widgets/song_row.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/smart_playlist_providers.dart';
import 'package:music_player/features/playlists/playlist_routes.dart';
import 'package:music_player/features/playlists/smart/smart_navigation.dart';

import '../../core/ui_test_kit.dart';
import 'layout_test_kit.dart';

/// The menus of a playlist, a smart playlist and their songs hold their words in every language,
/// at normal and at large text.
const Timeout _timeout = Timeout(Duration(seconds: 60));

void main() {
  setUpAll(loadAppFonts);

  Future<void> openPlaylist(WidgetTester tester) async {
    await pumpLayoutApp(tester);
    final id = (await tester.runAsync(
      () => containerOf(tester).read(playlistRepositoryProvider).watchPlaylists().first,
    ))!.first.playlist.id;
    await openLayout(tester, (context) => openPlaylistPage(context, id));
  }

  /// Taps the ⋮ in the top bar of the page in front.
  Future<void> openPageMenu(WidgetTester tester) async {
    final l10n = AppLocalizations.of(tester.element(find.byType(SongRow).first));
    await tester.tap(find.byTooltip(l10n.topBarMore).hitTestable());
    await settleLayout(tester);
    expect(find.byType(AppMenuChoice), findsWidgets);
  }

  /// Opens the menu of the first song that shows, as its ⋮ does.
  Future<void> openSongMenu(WidgetTester tester) async {
    tester.widget<SongRow>(find.byType(SongRow).first).onMore!();
    await settleLayout(tester);
    expect(find.byType(AppMenuChoice), findsWidgets);
  }

  testWidgets('the menu of a playlist', timeout: _timeout, (tester) async {
    await openPlaylist(tester);
    expectNoLayoutFaults(
      await menuFaultsOf(tester, 'Menu of a playlist', () => openPageMenu(tester)),
    );
  });

  testWidgets('the menu of a song', timeout: _timeout, (tester) async {
    await openPlaylist(tester);
    expectNoLayoutFaults(await menuFaultsOf(tester, 'Menu of a song', () => openSongMenu(tester)));
  });

  testWidgets('the menu of a smart playlist', timeout: _timeout, (tester) async {
    await pumpLayoutApp(tester);
    final id = (await tester.runAsync(
      () => containerOf(tester).read(smartPlaylistRepositoryProvider).create('Made-up rules', [
        SmartRule.start(SmartField.artist).copyWith(values: ['Artist A']),
      ]),
    ))!;
    await openLayout(tester, (context) => openSmartPlaylistPage(context, id));
    expectNoLayoutFaults(
      await menuFaultsOf(tester, 'Menu of a smart playlist', () => openPageMenu(tester)),
    );
  });
}
