import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/queries/library_song.dart';
import 'package:music_player/features/library/library_page.dart';
import 'package:music_player/features/library/library_groups.dart';
import 'package:music_player/features/library/song_list_page.dart';
import 'package:music_player/data/logic/song_sort.dart';
import 'package:music_player/shared/song_lists/song_entries_sliver.dart';
import 'package:music_player/features/library/songs_tab.dart';
import 'package:music_player/features/library/songs_tab_view_model.dart';
import 'package:music_player/features/styles/styles_tab.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';
import '../delete_test_kit.dart';

/// "Delete from phone" in the Library: the song ⋮ menu and the In-list Undo strip.
void main() {
  late AppDatabase db;
  late DeleteRecorder deletes;

  setUpAll(loadAppFonts);
  setUp(() {
    db = inMemoryDatabase();
    deletes = DeleteRecorder();
  });
  tearDown(() => db.close());

  Future<List<int>> seedLibrary() => seedSongs(db, [
    scannedSong(1, title: 'Paper Lanterns', artist: 'Made-up Band', album: 'Night Market'),
    scannedSong(2, title: 'Blue Static', artist: 'Made-up Band', album: 'Night Market'),
    scannedSong(3, title: 'Quiet Harbour', artist: '', album: ''),
  ]);

  Widget app(Widget page, {List<Override> overrides = const []}) => ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
      playerServiceProvider.overrideWithValue(FakePlayerService()),
      deletes.override,
      ...overrides,
    ],
    child: themedApp(page),
  );

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> deleteFromMenu(WidgetTester tester, String title) async {
    await tester.tap(find.byTooltip('More for $title'));
    await tester.pumpAndSettle();
    expect(openMenuLabels().last, 'Delete from phone');
    await tester.tap(find.text('Delete from phone'));
    await tester.pumpAndSettle();
  }

  testWidgets('Songs tab: ⋮ › Delete from phone (last) passes the song and its list', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final ids = (await tester.runAsync(seedLibrary))!;
    await tester.pumpWidget(app(const LibraryPage(stylesTab: StylesTabSliver())));
    await settle(tester);
    await deleteFromMenu(tester, 'Paper Lanterns');
    // Title order: Blue Static, Paper Lanterns, Quiet Harbour.
    expect(deletes.calls, [
      '${[ids[0]]} place:library-songs ${[ids[1], ids[0], ids[2]]}',
    ]);
  });

  testWidgets('an album page: ⋮ › Delete from phone passes the album list', (tester) async {
    usePhoneWindow(tester);
    final ids = (await tester.runAsync(seedLibrary))!;
    await tester.pumpWidget(
      app(
        SongListPage(
          title: 'Night Market',
          group: SongGroup(name: 'Night Market', songIds: [ids[1], ids[0]]),
          kind: SongListKind.album,
        ),
      ),
    );
    await settle(tester);
    await deleteFromMenu(tester, 'Blue Static');
    expect(deletes.calls, [
      '${[ids[1]]} place:(album, Night Market) ${[ids[1], ids[0]]}',
    ]);
  });

  group('Songs tab with group headers', () {
    LibrarySong song(int id, String title, String album) => LibrarySong(
      id: id,
      mediaStoreId: id,
      title: title,
      artist: 'Made-up Band',
      album: album,
      relativePath: 'Music/Test/',
      durationMs: 180000,
      dateAddedSec: 0,
    );
    final amber = song(11, 'Amber Road', 'Harbour Lights');
    final blue = song(12, 'Blue Static', 'Harbour Lights');
    final cold = song(13, 'Cold Lantern', 'Night Market');
    final dawn = song(14, 'Dawn Tram', 'Night Market');
    final allIds = [amber.id, blue.id, cold.id, dawn.id];
    const shownTexts = [
      'Harbour Lights',
      'Amber Road',
      'Blue Static',
      'Cold Lantern',
      'Night Market',
      'Dawn Tram',
    ];

    /// The Songs tab by album, showing [shown] (the others were deleted), with [deletedId]'s strip.
    Widget songsTab(List<LibrarySong> shown, int deletedId) {
      final entries = sortSongs(
        shown,
        const SongSortChoice(SongSortKey.album, SortDirection.ascending),
      );
      return app(
        const CustomScrollView(slivers: [SongsTabSliver()]),
        overrides: [
          songsTabProvider.overrideWith(
            (ref) async => SongsTabView(
              entries: entries,
              songIdsInOrder: [for (final s in shown) s.id],
              totalSongCount: shown.length,
              isFilterActive: false,
            ),
          ),
          showInListUndo(inListUndoFor(librarySongsListKey, allIds, deletedId)),
        ],
      );
    }

    testWidgets('the strip sits right after the song above the deleted one', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(songsTab([amber, blue, dawn], cold.id));
      await settle(tester);
      expect(itemsInOrder(shownTexts), [
        'Harbour Lights',
        'Amber Road',
        'Blue Static',
        'strip',
        'Night Market',
        'Dawn Tram',
      ]);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a deleted first song leaves the strip under the first header', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(songsTab([blue, cold, dawn], amber.id));
      await settle(tester);
      expect(itemsInOrder(shownTexts), [
        'Harbour Lights',
        'strip',
        'Blue Static',
        'Night Market',
        'Cold Lantern',
        'Dawn Tram',
      ]);
      await tester.pumpWidget(const SizedBox());
    });

    test('stripEntryIndex: after the song above, before the first song, or none', () {
      final entries = sortSongs([
        amber,
        blue,
        dawn,
      ], const SongSortChoice(SongSortKey.album, SortDirection.ascending));
      // Header, Amber, Blue, Header, Dawn.
      expect(stripEntryIndex(entries, 0), 1);
      expect(stripEntryIndex(entries, 2), 3);
      expect(stripEntryIndex(entries, 3), 5);
      expect(stripEntryIndex(entries, null), isNull);
    });
  });
}
