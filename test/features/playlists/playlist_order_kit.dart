import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/widgets/song_row.dart';
import 'package:music_player/data/clock.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/playlist_repository.dart';
import 'package:music_player/features/playlists/playlist_page.dart';
import 'package:music_player/features/playlists/playlists_actions.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';
import 'playlist_test_kit.dart';

/// Every third title takes two lines.
String titleOf(int index) =>
    index % 3 == 1 ? 'Number $index with a made-up name that needs a second line' : 'Number $index';

/// The page of a playlist with made-up songs, opened from a page before it.
class OrderPage {
  OrderPage._(this.tester, this.db, this.playlist, this.songs);

  final WidgetTester tester;
  final AppDatabase db;
  final int playlist;
  final List<int> songs;
  final List<List<int>> played = [];

  /// False: another tab was chosen. The shell then stops the page's tickers.
  final ValueNotifier<bool> isTabShown = ValueNotifier(true);

  PlaylistRepository get repository => PlaylistRepository(db, systemClock);

  /// [inPlaylist] are indexes of songs; by default each of [songCount] is in once.
  static Future<OrderPage> open(
    WidgetTester tester, {
    int songCount = 5,
    List<int>? inPlaylist,
    bool isMotionReduced = false,
  }) async {
    usePhoneWindow(tester);
    final db = inMemoryDatabase();
    final page = await tester.runAsync(() async {
      final songs = await seedSongs(db, [
        for (var i = 0; i < songCount; i++) scannedSong(i + 1, title: titleOf(i)),
      ]);
      final repository = PlaylistRepository(db, systemClock);
      final id = await repository.createWithSongs('Road trip', [
        for (final index in inPlaylist ?? List.generate(songCount, (i) => i)) songs[index],
      ]);
      return OrderPage._(tester, db, id, songs);
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          playlistsActionsProvider.overrideWithValue(
            PlaylistsActions(
              onPlaySongs: (ids, {startIndex = 0, listName, source, listId}) =>
                  page!.played.add(ids),
              onShuffleSongs:
                  (
                    _,
                    ids, {
                    listName,
                    isWholeLibrary = false,
                    withOptions = false,
                    source,
                    listId,
                    listKey,
                  }) async => page!.played.add(ids),
            ),
          ),
        ],
        child: themedApp(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ValueListenableBuilder(
                    valueListenable: page!.isTabShown,
                    builder: (_, isShown, child) => TickerMode(enabled: isShown, child: child!),
                    child: PlaylistPage(playlistId: page.playlist),
                  ),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
          disableAnimations: isMotionReduced,
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await settle(tester);
    await settle(tester);
    return page!;
  }

  /// The songs saved in the playlist, as their indexes.
  Future<List<int>> saved() async => (await tester.runAsync(
    () async => [for (final e in await repository.entries(playlist)) songs.indexOf(e.songId)],
  ))!;

  Finder title(int index) => find.text(titleOf(index));
  Finder row(int index) => find.ancestor(of: title(index), matching: find.byType(SongRow));
  double top(int index) => tester.getTopLeft(row(index)).dy;

  Future<void> scrollTo(double offset) async {
    position.jumpTo(offset);
    await tester.pump();
  }

  ScrollPosition get position =>
      tester.state<ScrollableState>(find.byType(Scrollable).first).position;

  /// Holds the song and lifts it.
  Future<TestGesture> hold(int index) async {
    final finger = await tester.startGesture(tester.getCenter(title(index)));
    await tester.pump(const Duration(milliseconds: 460));
    await tester.pump(const Duration(milliseconds: 16));
    return finger;
  }

  /// Moves the finger in small steps, a frame each.
  Future<void> drag(TestGesture finger, double distance) async {
    const steps = 10;
    for (var i = 0; i < steps; i++) {
      await finger.moveBy(Offset(0, distance / steps));
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  Future<void> drop(TestGesture finger) async {
    await finger.up();
    await settle(tester);
  }

  /// Lifts the song at the top and puts it below the second one.
  Future<void> moveFirstDown() async {
    final finger = await hold(0);
    await drag(finger, 70);
    await drop(finger);
  }

  Finder get handles => find.byIcon(AppIcons.dragIndicator);

  bool get isOn => find.text('Done').evaluate().isNotEmpty;

  /// Back to the page before it. A message stays on screen.
  Future<void> leave() async {
    Navigator.of(tester.element(find.byType(PlaylistPage))).pop();
    await settle(tester);
    await settle(tester);
    expect(find.byType(PlaylistPage), findsNothing);
  }

  Future<void> close() => closeDatabase(tester, db);
}
