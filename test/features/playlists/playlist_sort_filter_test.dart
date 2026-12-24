import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/selection/song_selection.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/delete/in_list_undo.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/widgets/app_menu.dart';
import 'package:music_player/core/widgets/empty_state.dart';
import 'package:music_player/core/widgets/pressable.dart';
import 'package:music_player/core/widgets/soft_buttons.dart';
import 'package:music_player/data/clock.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/song_sort.dart';
import 'package:music_player/data/repositories/playlist_repository.dart';
import 'package:music_player/features/playlists/playlist_page.dart';
import 'package:music_player/features/playlists/playlist_widgets.dart';
import 'package:music_player/features/playlists/playlists_actions.dart';
import 'package:music_player/features/playlists/remove_from_playlist.dart';
import 'package:music_player/features/playlists/shown_songs.dart';
import 'package:music_player/shared/song_lists/active_filter_chips.dart';

import '../../core/double_tap.dart';
import '../../core/ui_test_kit.dart';
import 'playlist_test_kit.dart';

/// Sort and Filter on a normal playlist's page. Song titles come from [madeUpSongs]: 0 Paper
/// Lanterns, 1 Glass River, 2 Éclair de lune, 3 夜の散歩, 4 Sunday Static; 0 and 1 are by Made-Up
/// Band.
void main() {
  late AppDatabase db;
  late List<int> ids;
  late int playlistId;
  late List<({List<int> songIds, int startIndex})> played;
  late List<List<int>> shuffled;

  setUpAll(loadAppFonts);

  const byTitle = SongSortChoice.initial();

  Future<void> openPlaylist(
    WidgetTester tester,
    List<int> songIndexes, {
    SongSortChoice? savedSort,
    Brightness brightness = Brightness.light,
    double textScale = 1,
  }) async {
    usePhoneWindow(tester);
    played = [];
    shuffled = [];
    await tester.runAsync(() async {
      (db, ids) = await seededDatabase();
      final repo = PlaylistRepository(db, systemClock);
      playlistId = await repo.create('Road trip');
      await repo.addSongs(playlistId, [for (final i in songIndexes) ids[i]]);
      if (savedSort != null) await repo.saveSort(playlistId, savedSort);
    });
    await tester.pumpWidget(
      pageApp(
        db,
        PlaylistPage(playlistId: playlistId),
        brightness: brightness,
        textScale: textScale,
        overrides: [
          playlistsActionsProvider.overrideWithValue(
            PlaylistsActions(
              onExportPlaylist: (_, _) {},
              onPlaySongs: (songIds, {startIndex = 0, shuffle = false, listName, source, listId}) =>
                  played.add((songIds: songIds, startIndex: startIndex)),
              onShuffleSongs:
                  (
                    _,
                    songIds, {
                    listName,
                    isWholeLibrary = false,
                    withOptions = false,
                    source,
                    listId,
                    listKey,
                  }) async => shuffled.add(songIds),
            ),
          ),
        ],
      ),
    );
  }

  /// Lets a write made by a tap reach the database and the page.
  Future<void> settleWrite(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await settle(tester);
    }
  }

  ProviderContainer containerOf(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(PlaylistPage)));

  PlaylistKey key() => (isSmart: false, id: playlistId);

  List<String> rowTitles(WidgetTester tester) => [
    for (final row in tester.widgetList<PlaylistSongRow>(find.byType(PlaylistSongRow)))
      row.song.title,
  ];

  Future<void> filterByName(WidgetTester tester, String name) async {
    containerOf(tester).read(playlistFilterProvider(key()).notifier).setName(name);
    await settle(tester);
  }

  bool isFilterOn(WidgetTester tester) =>
      !containerOf(tester).read(playlistFilterProvider(key())).isEmpty;

  Finder heroButton(IconData icon) =>
      find.ancestor(of: find.byIcon(icon), matching: find.byType(Pressable)).first;

  testWidgets('a picked sort is saved; Play and a tapped song follow it, not the own order', (
    tester,
  ) async {
    await openPlaylist(tester, [4, 0, 1]);
    await settle(tester);
    expect(rowTitles(tester), ['Sunday Static', 'Paper Lanterns', 'Glass River']);
    await tester.tap(find.text('My order'));
    await settle(tester);
    expect(find.text('Hold a song and drag it to change this order'), findsOneWidget);
    await tester.tap(find.text('Title'));
    await tester.pump();
    await tester.tap(find.text('Done'));
    await settleWrite(tester);
    expect(rowTitles(tester), ['Glass River', 'Paper Lanterns', 'Sunday Static']);
    final repo = PlaylistRepository(db, systemClock);
    final saved = await tester.runAsync(
      () async => (await repo.playlistById(playlistId), await repo.entries(playlistId)),
    );
    expect(saved!.$1!.sort, byTitle);
    expect([for (final entry in saved.$2) entry.songId], [ids[4], ids[0], ids[1]]);

    final inOrder = [ids[1], ids[0], ids[4]];
    await tester.tap(heroButton(AppIcons.playArrow));
    await tester.tap(find.text('Paper Lanterns'));
    expect(played.first.songIds, inOrder);
    expect(played.last.songIds, inOrder);
    expect([for (final play in played) play.startIndex], [0, 1]);
    await closeDatabase(tester, db);
  });

  testWidgets('a filter: "2 of 4 songs", its chip, and Play, Shuffle and Select use those songs', (
    tester,
  ) async {
    await openPlaylist(tester, [4, 0, 2, 1]);
    await settle(tester);
    expect(find.text('4 songs · 12 min'), findsOneWidget);
    await tester.tap(find.byType(SoftFilterButton));
    // The songs' tags load in an isolate that needs a round for each of its queries.
    for (var i = 0; i < 4; i++) {
      await settleWrite(tester);
    }
    await tester.enterText(find.byType(TextField), 'made-up');
    await settle(tester);
    expect(isFilterOn(tester), isTrue, reason: 'the sheet did not end the filter');
    Navigator.of(tester.element(find.byType(TextField))).pop();
    await settle(tester);
    expect(isFilterOn(tester), isTrue);

    expect(find.text('2 of 4 songs · 6 min'), findsOneWidget);
    expect(rowTitles(tester), ['Paper Lanterns', 'Glass River']);
    final shownIds = [ids[0], ids[1]];
    await tester.tap(heroButton(AppIcons.playArrow));
    await tester.tap(heroButton(AppIcons.shuffle));
    expect(played.single.songIds, shownIds);
    expect(shuffled.single, shownIds);

    await tester.tap(find.byTooltip('More options'));
    await settle(tester);
    await tester.tap(find.text('Select songs'));
    await settle(tester);
    expect(containerOf(tester).read(songSelectionProvider).listSongIds, shownIds);
    await closeDatabase(tester, db);
  });

  testWidgets('Remove from playlist takes out the tapped row of a song that is in it twice', (
    tester,
  ) async {
    // Filtered to Made-Up Band and sorted by title: Glass River, then Paper Lanterns twice.
    await openPlaylist(tester, [4, 0, 2, 1, 0, 3], savedSort: byTitle);
    await settle(tester);
    await filterByName(tester, 'made-up');
    expect(rowTitles(tester), ['Glass River', 'Paper Lanterns', 'Paper Lanterns']);

    Future<List<int>> entries() async => (await tester.runAsync(() async {
      final entries = await PlaylistRepository(db, systemClock).entries(playlistId);
      return [for (final entry in entries) entry.songId];
    }))!;

    final row = tester.widgetList<PlaylistSongRow>(find.byType(PlaylistSongRow)).last;
    row.onRemoveFromPlaylist!();
    await settleWrite(tester);
    expect(await entries(), [
      for (final i in [4, 0, 2, 1, 3]) ids[i],
    ]);
    expect(rowTitles(tester), ['Glass River', 'Paper Lanterns']);

    await tester.tap(find.text('Undo'));
    await settleWrite(tester);
    expect(await entries(), [
      for (final i in [4, 0, 2, 1, 0, 3]) ids[i],
    ]);

    final first = tester.widgetList<PlaylistSongRow>(find.byType(PlaylistSongRow)).elementAt(1);
    first.onRemoveFromPlaylist!();
    await settleWrite(tester);
    expect(await entries(), [
      for (final i in [4, 2, 1, 0, 3]) ids[i],
    ]);
    await closeDatabase(tester, db);
  });

  testWidgets('the filter ends when another page covers the playlist; the sort stays', (
    tester,
  ) async {
    await openPlaylist(tester, [4, 0, 1], savedSort: byTitle);
    await settle(tester);
    await filterByName(tester, 'glass');
    await tester.tap(find.byType(SoftSortButton));
    await settle(tester);
    expect(isFilterOn(tester), isTrue, reason: 'a sheet is not another page');
    Navigator.of(tester.element(find.text('Done'))).pop();
    await settle(tester);
    expect(rowTitles(tester), ['Glass River']);

    final navigator = Navigator.of(tester.element(find.byType(PlaylistPage)));
    navigator.push(MaterialPageRoute<void>(builder: (_) => const Scaffold()));
    await tester.pumpAndSettle();
    navigator.pop();
    await tester.pumpAndSettle();
    expect(isFilterOn(tester), isFalse);
    expect(rowTitles(tester), ['Glass River', 'Paper Lanterns', 'Sunday Static']);
    await closeDatabase(tester, db);
  });

  testWidgets('a change of filter or sort goes back up to the Sort line, and never down', (
    tester,
  ) async {
    await openPlaylist(tester, [
      for (var i = 0; i < 8; i++) ...[0, 1, 2, 3, 4],
    ]);
    await settle(tester);
    final position = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    double sortLineTop() => tester.getTopLeft(find.byType(SoftButtonBar)).dy;

    await filterByName(tester, 'a');
    expect(position.pixels, 0);

    for (final change in <void Function()>[
      () => containerOf(tester).read(playlistFilterProvider(key()).notifier).setName('e'),
      () => containerOf(tester).read(playlistSortProvider(key()).notifier).pick(byTitle),
    ]) {
      position.jumpTo(900);
      await settle(tester);
      change();
      await settleWrite(tester);
      expect(sortLineTop(), AppSizes.topBarHeight);
    }
    await closeDatabase(tester, db);
  });

  testWidgets('no song matches: Play and Shuffle stay but are off, and Clear filters helps', (
    tester,
  ) async {
    await openPlaylist(tester, [0, 1]);
    await settle(tester);
    await filterByName(tester, 'nothing like this');
    expect(find.text('0 of 2 songs'), findsOneWidget);
    for (final icon in [AppIcons.playArrow, AppIcons.shuffle]) {
      final button = tester.widget<Pressable>(heroButton(icon));
      expect((button.onTap, button.onLongPress), (null, null));
    }
    await tester.ensureVisible(find.text('Clear filters'));
    await tester.tap(find.text('Clear filters'));
    await settle(tester);
    expect(find.text('2 songs · 6 min'), findsOneWidget);
    expect(tester.widget<Pressable>(heroButton(AppIcons.playArrow)).onTap, isNotNull);
    await closeDatabase(tester, db);
  });

  testWidgets('the Undo strip of a deleted song stays when a filter leaves no song', (
    tester,
  ) async {
    await openPlaylist(tester, [0, 1]);
    await settle(tester);
    var isUndone = false;
    // Song 4 was the first of three.
    containerOf(tester)
        .read(inListUndoProvider.notifier)
        .show(
          InListUndo(
            listKey: playlistListKey(playlistId),
            songIdsBefore: [ids[4], ids[0], ids[1]],
            songId: ids[4],
            title: 'Sunday Static',
            onUndo: () => isUndone = true,
          ),
        );
    await settle(tester);
    expect(find.byType(InListUndoStrip), findsOneWidget);
    await filterByName(tester, 'nothing like this');
    expect(find.text('0 of 2 songs'), findsOneWidget);
    expect(
      tester.getBottomLeft(find.byType(InListUndoStrip)).dy,
      lessThanOrEqualTo(tester.getTopLeft(find.byType(EmptyState)).dy),
    );
    await tester.ensureVisible(find.text('Undo'));
    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect(isUndone, isTrue);
    expect(find.byType(InListUndoStrip), findsNothing);
    await closeDatabase(tester, db);
  });

  for (final button in ['the × of a filter', 'Clear filters']) {
    testWidgets('a double tap on $button plays no song', (tester) async {
      await openPlaylist(tester, [4, 0, 2, 1]);
      await settle(tester);
      final isClear = button == 'Clear filters';
      await filterByName(tester, isClear ? 'nothing like this' : 'made-up');
      final target = isClear ? find.text(button) : find.byType(ActiveFilterChip);
      await tester.ensureVisible(target);
      await tester.pump();
      await doubleTap(tester, target);
      await settle(tester);
      expect(isFilterOn(tester), isFalse);
      expect(played, isEmpty);
      await closeDatabase(tester, db);
    });
  }

  testWidgets('a double tap on Undo of a deleted song plays no song', (tester) async {
    await openPlaylist(tester, [0, 1, 2]);
    await settle(tester);
    containerOf(tester)
        .read(inListUndoProvider.notifier)
        .show(
          InListUndo(
            listKey: playlistListKey(playlistId),
            songIdsBefore: [ids[4], ids[0], ids[1], ids[2]],
            songId: ids[4],
            title: 'Sunday Static',
            onUndo: () {},
          ),
        );
    await settle(tester);
    final undo = tester.getCenter(find.text('Undo'));
    await doubleTapAt(tester, undo);
    await settle(tester);
    expect(find.byType(InListUndoStrip), findsNothing);
    expect(played, isEmpty);
    expect(find.byType(AppMenuChoice), findsNothing);
    await closeDatabase(tester, db);
  });

  testWidgets('with a filter on, holding a song says so and offers My order', (tester) async {
    await openPlaylist(tester, [4, 0, 1]);
    await settle(tester);
    await filterByName(tester, 'glass');
    await tester.longPress(find.text('Glass River'));
    await settle(tester);
    expect(find.text('A filter is on'), findsOneWidget);
    expect(find.text('Done'), findsNothing);
    await tester.tap(find.text('Use my order'));
    await settleWrite(tester);
    expect(isFilterOn(tester), isFalse);
    await closeDatabase(tester, db);
  });

  testWidgets('Reorder first switches to My order and clears the filter', (tester) async {
    await openPlaylist(tester, [4, 0, 1], savedSort: byTitle);
    await settle(tester);
    await filterByName(tester, 'glass');
    await tester.tap(find.byTooltip('More options'));
    await settle(tester);
    await tester.tap(find.text('Reorder'));
    await settleWrite(tester);
    expect(find.text('3 songs · 9 min'), findsOneWidget);
    expect(isFilterOn(tester), isFalse);
    expect(containerOf(tester).read(playlistSortProvider(key())), const SongSortChoice.myOrder());
    expect(find.text('Done'), findsOneWidget);
    await closeDatabase(tester, db);
  });

  for (final variant in themeVariants) {
    testWidgets('Sort, Filter and chips are readable and easy to tap (${variant.name})', (
      tester,
    ) async {
      await openPlaylist(
        tester,
        [4, 0, 1],
        savedSort: byTitle,
        brightness: variant.brightness,
        textScale: variant.textScale,
      );
      await settle(tester);
      await filterByName(tester, 'made-up');
      await expectAccessibleTapTargets(tester);
      expect(tester.takeException(), isNull);
      await closeDatabase(tester, db);
    });
  }
}
