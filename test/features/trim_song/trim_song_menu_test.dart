import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/song_file/song_file_menu.dart';
import 'package:music_player/core/song_file/song_file_seam.dart';
import 'package:music_player/core/widgets/app_menu.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/library/library_page.dart';
import 'package:music_player/features/styles/styles_tab.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/shared/song_menu/song_actions.dart';
import 'package:music_player/shared/song_menu/song_menu.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';
import '../delete_test_kit.dart';

/// "Trim song" and "Save as a song file…" in the song ⋮ menus: right after Edit tags, only when the
/// app wires them.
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

  Future<void> openLibraryMenu(
    WidgetTester tester,
    SongActions actions, {
    OpenSongFile? openSongFile,
  }) async {
    usePhoneWindow(tester);
    await tester.runAsync(() => seedSongs(db, [scannedSong(1, title: 'Paper Lanterns')]));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
          playerServiceProvider.overrideWithValue(FakePlayerService()),
          songActionsProvider.overrideWithValue(actions),
          if (openSongFile != null) songFileMenuProvider.overrideWithValue(openSongFile),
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
    await openLibraryMenu(
      tester,
      SongActions(editTags: (_, _, {listName}) {}, trimSong: (_, songId) => opened.add(songId)),
    );
    final labels = openMenuLabels();
    expect(labels.indexOf('Trim song'), labels.indexOf('Edit tags') + 1);
    await tester.tap(find.text('Trim song'));
    await tester.pumpAndSettle();
    expect(opened, hasLength(1));
  });

  testWidgets('Library: no Trim song when the app has not wired it', (tester) async {
    await openLibraryMenu(tester, const SongActions());
    expect(openMenuLabels(), isNot(contains('Trim song')));
    expect(openMenuLabels(), isNot(contains('Save as a song file…')));
  });

  testWidgets('Library: ⋮ › Save as a song file… comes after Trim song, for that song', (
    tester,
  ) async {
    final opened = <int>[];
    await openLibraryMenu(
      tester,
      SongActions(trimSong: (_, _) {}),
      openSongFile: (_, songId) => opened.add(songId),
    );
    final labels = openMenuLabels();
    expect(labels.indexOf('Save as a song file…'), labels.indexOf('Trim song') + 1);
    await tester.tap(find.text('Save as a song file…'));
    await tester.pumpAndSettle();
    expect(opened, [(await tester.runAsync(() => db.select(db.songs).getSingle()))!.id]);
  });

  testWidgets('Outside a song list: ⋮ › Trim song after Edit tags, with the song id', (
    tester,
  ) async {
    final opened = <int>[];
    late List<AppMenuItem> items;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          songActionsProvider.overrideWithValue(
            SongActions(
              editTags: (_, _, {listName}) {},
              trimSong: (_, songId) => opened.add(songId),
            ),
          ),
        ],
        child: themedApp(
          Consumer(
            builder: (context, ref, _) {
              items = songMenuItems(context, ref, songId: 7, album: '', artist: '');
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    final labels = [for (final item in items) item.label];
    expect(labels.indexOf('Trim song'), labels.indexOf('Edit tags') + 1);
    items.firstWhere((item) => item.label == 'Trim song').onSelected();
    expect(opened, [7]);
  });
}
