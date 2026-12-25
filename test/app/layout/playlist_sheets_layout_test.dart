import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/playlists/playlist_name_sheet.dart';
import 'package:music_player/features/playlists/playlist_page.dart';
import 'package:music_player/features/playlists/playlist_routes.dart';
import 'package:music_player/shared/song_lists/active_filter_chips.dart';
import 'package:music_player/shared/song_lists/filter_sheet.dart';
import 'package:music_player/shared/song_lists/sort_sheet.dart';

import '../../core/ui_test_kit.dart';
import 'layout_test_kit.dart';

/// The sheets of a playlist hold their words in every language, at normal and at large
/// text.
void main() {
  setUpAll(loadAppFonts);

  Future<int> openPlaylist(WidgetTester tester) async {
    await pumpLayoutApp(tester);
    final id = (await tester.runAsync(
      () => containerOf(tester).read(playlistRepositoryProvider).watchPlaylists().first,
    ))!.first.playlist.id;
    await openLayout(tester, (context) => openPlaylistPage(context, id));
    return id;
  }

  testWidgets('Sort songs of a playlist', (tester) async {
    await openPlaylist(tester);
    await tapLayout(tester, find.byType(SongSortButton).first);
    expect(find.byType(SortSheet), findsOne);
    await expectLayoutHolds(tester, 'Sort playlist');
  });

  testWidgets('Filter songs of a playlist', (tester) async {
    await openPlaylist(tester);
    await tapLayout(tester, find.byType(SongFilterButton).first);
    expect(find.byType(FilterSheet), findsOne);
    await expectLayoutHolds(tester, 'Filter playlist');
  });

  testWidgets('Rename playlist, with a name that is taken', (tester) async {
    await openPlaylist(tester);
    final names = containerOf(tester).read(playlistRepositoryProvider);
    await tester.runAsync(() => names.createWithSongs('Evening', const []));
    void open(BuildContext context) {
      final l10n = AppLocalizations.of(context);
      unawaited(
        showPlaylistNameSheet(
          context,
          title: l10n.playlistsNameRenameTitle,
          subtitle: l10n.playlistsRowSongs(14),
          initialName: 'Made-up list',
          confirmLabel: l10n.playlistsRename,
          renamingPlaylistId: 1,
        ),
      );
    }

    final faults = await menuFaultsOf(tester, 'Rename', () async {
      open(tester.element(find.byType(PlaylistPage)));
      await settleLayout(tester);
      await tester.enterText(find.byType(TextField), 'Evening');
    });
    expectNoLayoutFaults(faults);
  });

  testWidgets('Rename playlist', (tester) async {
    await openPlaylist(tester);
    void open(BuildContext context) {
      final l10n = AppLocalizations.of(context);
      unawaited(
        showPlaylistNameSheet(
          context,
          title: l10n.playlistsNameRenameTitle,
          subtitle: l10n.playlistsRowSongs(14),
          initialName: 'Made-up list',
          confirmLabel: l10n.playlistsRename,
          renamingPlaylistId: 1,
        ),
      );
    }

    final faults = await menuFaultsOf(
      tester,
      'Rename',
      () async => open(tester.element(find.byType(PlaylistPage))),
    );
    expectNoLayoutFaults(faults);
  });
}
