import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/data/playlist_import/playlist_file_parser.dart';
import 'package:music_player/data/playlist_import/playlist_import_result.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/playlists/add_songs_sheet.dart';
import 'package:music_player/features/playlists/import/playlist_import_sheet.dart';
import 'package:music_player/features/playlists/playlist_name_sheet.dart';
import 'package:music_player/features/playlists/playlist_routes.dart';

import '../../core/ui_test_kit.dart';
import 'layout_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<int> playlistId(WidgetTester tester) async => (await tester.runAsync(
    () => containerOf(tester).read(playlistRepositoryProvider).watchPlaylists().first,
  ))!.first.playlist.id;

  testWidgets('a playlist', (tester) async {
    await pumpLayoutApp(tester);
    final id = await playlistId(tester);
    await openLayout(tester, (context) => openPlaylistPage(context, id));
    await expectLayoutHolds(tester, 'A playlist');
  });

  testWidgets('Liked songs', (tester) async {
    await pumpLayoutApp(tester);
    await openLayout(tester, openFavouritesPage);
    await expectLayoutHolds(tester, 'Liked songs');
  });

  testWidgets('New playlist', (tester) async {
    await pumpLayoutApp(tester);
    await openLayout(tester, (context) {
      final l10n = AppLocalizations.of(context);
      unawaited(
        showPlaylistNameSheet(
          context,
          title: l10n.playlistsNew,
          subtitle: '',
          initialName: '',
          confirmLabel: l10n.playlistsCreate,
        ),
      );
    });
    await expectLayoutHolds(tester, 'New playlist');
  });

  testWidgets('Add songs', (tester) async {
    await pumpLayoutApp(tester);
    final id = await playlistId(tester);
    await openLayout(
      tester,
      (context) => showAddSongsSheet(context, playlistId: id, name: 'Made-up list'),
    );
    await expectLayoutHolds(tester, 'Add songs');
  });

  testWidgets('an imported playlist', (tester) async {
    await pumpLayoutApp(tester);
    await openLayout(
      tester,
      (context) => showPlaylistImportSheet(
        context,
        const PlaylistImportDone(
          playlistId: 1,
          playlistName: 'Made-up list 2',
          baseName: 'Made-up list',
          songCount: 3,
          lineCount: 5,
          missing: [
            PlaylistFileEntry(location: '/storage/a.mp3', displayName: 'Made-up song 90'),
            PlaylistFileEntry(location: '/storage/b.mp3', displayName: 'Made-up song 91'),
          ],
        ),
      ),
    );
    await expectLayoutHolds(tester, 'Imported playlist');
  });
}
