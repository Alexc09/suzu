import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/delete/in_list_undo.dart';
import 'package:music_player/core/selection/song_selection.dart';
import 'package:music_player/core/widgets/list_skeleton.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/library/library_page.dart';
import 'package:music_player/features/library/library_seams.dart';
import 'package:music_player/features/library/library_song_row.dart';
import 'package:music_player/features/library/song_list_page.dart';
import 'package:music_player/features/styles/styles_tab.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';

/// An open album, artist or folder page follows its group in the library.
void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late LibraryRepository library;
  late List<String> played;

  /// Paper Lanterns, Blue Static (Night Market), Quiet Harbour (Harbour Lights), Neon Orchard (none).
  late List<int> ids;

  setUpAll(loadAppFonts);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// The Library page, with [extraSongs] more songs on Night Market.
  Future<void> start(WidgetTester tester, {int extraSongs = 0}) async {
    usePhoneWindow(tester);
    db = inMemoryDatabase();
    addTearDown(() => tester.runAsync(db.close));
    played = [];
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
        playerServiceProvider.overrideWithValue(FakePlayerService()),
        librarySongActionsProvider.overrideWithValue(
          LibrarySongActions(
            playSongs: (ids, {startIndex = 0, listName, source, listKey}) async =>
                played.add('$listName $ids'),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    library = container.read(libraryRepositoryProvider);
    ids = (await tester.runAsync(
      () => seedSongs(db, [
        scannedSong(1, title: 'Paper Lanterns', artist: 'Made-up Band', album: 'Night Market'),
        scannedSong(2, title: 'Blue Static', artist: 'Made-up Band', album: 'Night Market'),
        scannedSong(
          3,
          title: 'Quiet Harbour',
          artist: 'Imaginary Duo',
          album: 'Harbour Lights',
          relativePath: 'Music/Other/',
        ),
        scannedSong(4, title: 'Neon Orchard', artist: 'Pretend Singer', album: ''),
        for (var i = 0; i < extraSongs; i++)
          scannedSong(
            100 + i,
            title: 'Song ${'$i'.padLeft(2, '0')}',
            artist: 'Made-up Band',
            album: 'Night Market',
          ),
      ]),
    ))!;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: themedApp(const LibraryPage(stylesTab: StylesTabSliver())),
      ),
    );
    await settle(tester);
  }

  Future<void> open(WidgetTester tester, SongListKind kind, String name) async {
    await tester.runAsync(
      () => openSongGroup(tester.element(find.byType(LibraryPage)), kind, name),
    );
    await settle(tester);
    expect(find.byType(SongListPage), findsOneWidget);
  }

  Future<void> edit(WidgetTester tester, Map<int, SongsCompanion> rows) async {
    await tester.runAsync(() => library.updateSongRows(rows));
    await settle(tester);
  }

  List<int> shown(WidgetTester tester) => [
    for (final row in tester.widgetList<LibrarySongRow>(
      find.descendant(of: find.byType(SongListPage), matching: find.byType(LibrarySongRow)),
    ))
      row.song.id,
  ];

  testWidgets('an album: a song that joins, a new title order and a song that leaves', (
    tester,
  ) async {
    await start(tester);
    await open(tester, SongListKind.album, 'Night Market');
    expect(shown(tester), [ids[1], ids[0]]);

    await edit(tester, {ids[2]: const SongsCompanion(album: Value('Night Market'))});
    expect(shown(tester), [ids[1], ids[0], ids[2]]);
    expect(find.text('3 songs'), findsOneWidget);

    await edit(tester, {ids[2]: const SongsCompanion(title: Value('A Quiet Harbour'))});
    expect(shown(tester), [ids[2], ids[1], ids[0]]);
    await tester.tap(find.text('Play'));
    expect(played, [
      'Night Market ${[ids[2], ids[1], ids[0]]}',
    ]);

    await edit(tester, {ids[1]: const SongsCompanion(album: Value('Harbour Lights'))});
    expect(shown(tester), [ids[2], ids[0]]);
  });

  testWidgets('an album follows a changed track number, and plays in that order', (tester) async {
    await start(tester);
    await open(tester, SongListKind.album, 'Night Market');
    await edit(tester, {
      ids[0]: const SongsCompanion(trackNumber: Value(1)),
      ids[1]: const SongsCompanion(trackNumber: Value(2)),
    });
    expect(shown(tester), [ids[0], ids[1]]);
    await tester.tap(find.text('Play'));
    expect(played, [
      'Night Market ${[ids[0], ids[1]]}',
    ]);
    await edit(tester, {ids[0]: const SongsCompanion(trackNumber: Value(3))});
    expect(shown(tester), [ids[1], ids[0]]);
  });

  testWidgets('an artist and a folder', (tester) async {
    await start(tester);
    await open(tester, SongListKind.artist, 'Made-up Band');
    await edit(tester, {ids[2]: const SongsCompanion(artist: Value('Made-up Band'))});
    expect(shown(tester), [ids[1], ids[0], ids[2]]);
    Navigator.of(tester.element(find.byType(SongListPage))).pop();
    await tester.pumpAndSettle();

    await open(tester, SongListKind.folder, 'Test');
    expect(shown(tester), [ids[1], ids[3], ids[0]]);
    await edit(tester, {ids[2]: const SongsCompanion(relativePath: Value('Music/Test/'))});
    expect(shown(tester), [ids[1], ids[3], ids[0], ids[2]]);
  });

  testWidgets('"Unknown album" follows the songs without an album', (tester) async {
    await start(tester);
    await tester.tap(find.text('Albums'));
    await settle(tester);
    await tester.tap(find.text('Unknown album').last);
    await settle(tester);
    expect(shown(tester), [ids[3]]);
    await edit(tester, {ids[0]: const SongsCompanion(album: Value(''))});
    expect(shown(tester), [ids[3], ids[0]]);
  });

  testWidgets('the album renamed to one that exists: the page keeps its own songs, and follows '
      'the album again after Undo', (tester) async {
    await start(tester);
    await open(tester, SongListKind.album, 'Night Market');
    const renamed = SongsCompanion(album: Value('Harbour Lights'));
    await edit(tester, {ids[0]: renamed, ids[1]: renamed});
    expect(find.text('Night Market'), findsWidgets);
    expect(shown(tester), [ids[1], ids[0]]);

    await tester.runAsync(() => library.setSongsMissing([ids[1]], isMissing: true));
    await settle(tester);
    expect(shown(tester), [ids[0]], reason: 'a song that is no longer on the phone goes');
    await tester.runAsync(() => library.setSongsMissing([ids[1]], isMissing: false));

    const back = SongsCompanion(album: Value('Night Market'));
    await edit(tester, {ids[0]: back, ids[1]: back});
    expect(shown(tester), [ids[1], ids[0]]);
    await edit(tester, {ids[2]: back});
    expect(shown(tester), [ids[1], ids[0], ids[2]]);
  });

  testWidgets('selection mode and the In-list Undo strip go on in the changed list', (
    tester,
  ) async {
    await start(tester);
    await open(tester, SongListKind.album, 'Night Market');
    await tester.longPress(find.text('Blue Static').last);
    await tester.pumpAndSettle();
    await edit(tester, {ids[2]: const SongsCompanion(album: Value('Night Market'))});
    final selection = container.read(songSelectionProvider);
    expect(selection.selectedIds, [ids[1]]);
    expect(selection.listSongIds, [ids[1], ids[0], ids[2]]);
    container.read(songSelectionProvider.notifier).exit();

    container
        .read(inListUndoProvider.notifier)
        .show(
          InListUndo(
            listKey: selection.listKey!,
            songIdsBefore: selection.listSongIds,
            songId: ids[0],
            title: 'Paper Lanterns',
            onUndo: () {},
          ),
        );
    await tester.runAsync(() => library.setSongsMissing([ids[0]], isMissing: true));
    await settle(tester);
    expect(shown(tester), [ids[1], ids[2]]);
    final stripY = tester.getCenter(find.byType(InListUndoStrip)).dy;
    expect(stripY, greaterThan(tester.getCenter(find.text('Blue Static').last).dy));
    expect(stripY, lessThan(tester.getCenter(find.text('Quiet Harbour').last).dy));

    container.read(inListUndoProvider.notifier).hide();
    await tester.runAsync(() => library.setSongsMissing([ids[0]], isMissing: false));
    await settle(tester);
    expect(shown(tester), [ids[1], ids[0], ids[2]]);
  });

  testWidgets('a change keeps the scroll place, with no loading rows in between', (tester) async {
    await start(tester, extraSongs: 40);
    await open(tester, SongListKind.album, 'Night Market');
    final scrollView = find.descendant(
      of: find.byType(SongListPage),
      matching: find.byType(CustomScrollView),
    );
    await tester.drag(scrollView, const Offset(0, -900));
    await tester.pumpAndSettle();
    double offset() => tester
        .state<ScrollableState>(
          find.descendant(of: scrollView, matching: find.byType(Scrollable)).first,
        )
        .position
        .pixels;
    final before = offset();
    expect(before, greaterThan(500));

    await tester.runAsync(
      () => library.updateSongRows({ids.last: const SongsCompanion(title: Value('Song 15b'))}),
    );
    for (var frame = 0; frame < 30; frame++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.byType(ListSkeleton), findsNothing);
      expect(shown(tester), isNotEmpty);
      expect(offset(), before);
    }
    final rows = shown(tester);
    expect(rows, contains(ids.last));
    expect(rows[rows.indexOf(ids.last) - 1], ids[4 + 15]);
  });
}
