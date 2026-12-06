import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/library/library_page.dart';
import 'package:music_player/features/library/library_seams.dart';
import 'package:music_player/features/search/search_actions.dart';
import 'package:music_player/features/search/search_engine.dart';
import 'package:music_player/features/search/search_song_menu.dart';
import 'package:music_player/features/styles/styles_tab.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';
import '../delete_test_kit.dart';

/// "Trim song" in the song ⋮ menus: right after Edit tags, only when the app wires it.
void main() {
  late AppDatabase db;

  setUpAll(loadAppFonts);
  setUp(() => db = inMemoryDatabase());
  tearDown(() => db.close());

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> openLibraryMenu(WidgetTester tester, LibrarySongActions actions) async {
    usePhoneWindow(tester);
    await tester.runAsync(() => seedSongs(db, [scannedSong(1, title: 'Paper Lanterns')]));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
          playerServiceProvider.overrideWithValue(FakePlayerService()),
          librarySongActionsProvider.overrideWithValue(actions),
        ],
        child: themedApp(const LibraryPage(stylesTab: StylesTabSliver())),
      ),
    );
    await settle(tester);
    await tester.tap(find.byTooltip('More for Paper Lanterns'));
    await tester.pumpAndSettle();
  }

  testWidgets('Library: ⋮ › Trim song comes after Edit tags and opens for that one song', (
    tester,
  ) async {
    final opened = <int>[];
    await openLibraryMenu(tester, LibrarySongActions(trimSong: (_, songId) => opened.add(songId)));
    final labels = openMenuLabels();
    expect(labels.indexOf('Trim song'), labels.indexOf('Edit tags') + 1);
    await tester.tap(find.text('Trim song'));
    await tester.pumpAndSettle();
    expect(opened, hasLength(1));
  });

  testWidgets('Library: no Trim song when the app has not wired it', (tester) async {
    await openLibraryMenu(tester, const LibrarySongActions());
    expect(openMenuLabels(), isNot(contains('Trim song')));
  });

  testWidgets('Search: ⋮ › Trim song after Edit tags, with the song id', (tester) async {
    final opened = <int>[];
    late BuildContext pageContext;
    await tester.pumpWidget(
      themedApp(
        Builder(
          builder: (context) {
            pageContext = context;
            return const SizedBox();
          },
        ),
      ),
    );
    final items = searchSongMenuItems(
      pageContext: pageContext,
      actions: SearchActions(onEditTags: (_, _) {}, onTrimSong: (_, songId) => opened.add(songId)),
      deleteSongs: (_, _, {place}) async {},
      song: const SearchSong(
        id: 7,
        title: 'Blue Static',
        artist: '',
        album: '',
        albumId: 0,
        durationMs: 1000,
      ),
    );
    final labels = [for (final item in items) item.label];
    expect(labels.indexOf('Trim song'), labels.indexOf('Edit tags') + 1);
    items.firstWhere((item) => item.label == 'Trim song').onSelected();
    expect(opened, [7]);
  });
}
