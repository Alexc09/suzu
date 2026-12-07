import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/selection/song_selection.dart';
import 'package:music_player/data/clock.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/repositories/favourites_repository.dart';
import 'package:music_player/data/repositories/playlist_repository.dart';
import 'package:music_player/features/playlists/favourites_page.dart';
import 'package:music_player/features/playlists/playlist_page.dart';

import '../../core/ui_test_kit.dart';
import '../delete_test_kit.dart';
import 'playlist_test_kit.dart';

/// "Delete from phone" and selection mode on a playlist and Favourites. Song titles come from
/// [madeUpSongs]: 0 Paper Lanterns, 1 Glass River, 2 Éclair de lune.
void main() {
  late AppDatabase db;
  late List<int> ids;
  late DeleteRecorder deletes;

  setUpAll(loadAppFonts);

  /// The made-up songs and a playlist "Road trip" holding [songIndexes] (a song may repeat).
  Future<int> seedPlaylist(WidgetTester tester, List<int> songIndexes) async {
    deletes = DeleteRecorder();
    return (await tester.runAsync(() async {
      (db, ids) = await seededDatabase();
      final repo = PlaylistRepository(db, systemClock);
      final id = await repo.create('Road trip');
      await repo.addSongs(id, [for (final i in songIndexes) ids[i]]);
      return id;
    }))!;
  }

  ProviderContainer containerOf(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));

  testWidgets('playlist ⋮ › Delete from phone (last) passes the song and the playlist', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final playlistId = await seedPlaylist(tester, [0, 1, 0]);
    await tester.pumpWidget(
      pageApp(db, PlaylistPage(playlistId: playlistId), overrides: [deletes.override]),
    );
    await settle(tester);
    await tester.tap(find.byTooltip('More for Glass River'));
    await settle(tester);
    expect(openMenuLabels().last, 'Delete from phone');
    await tester.tap(find.text('Delete from phone'));
    await settle(tester);
    expect(deletes.calls, [
      '${[ids[1]]} place:(playlist, $playlistId) ${[ids[0], ids[1], ids[0]]}',
    ]);
    await closeDatabase(tester, db);
  });

  testWidgets('a playlist with a song twice shows both and selects without errors', (tester) async {
    usePhoneWindow(tester);
    final playlistId = await seedPlaylist(tester, [0, 1, 0]);
    await tester.pumpWidget(pageApp(db, PlaylistPage(playlistId: playlistId)));
    await settle(tester);
    expect(find.text('Paper Lanterns'), findsNWidgets(2));

    // Holding a song drags it; the ⋮ selects.
    await tester.tap(find.byTooltip('More options'));
    await settle(tester);
    await tester.tap(find.text('Select songs'));
    await settle(tester);
    await tester.longPress(find.text('Paper Lanterns').last);
    await settle(tester);
    final selection = containerOf(tester).read(songSelectionProvider);
    expect(selection.isActive, isTrue);
    expect(selection.listKey, ('playlist', playlistId));
    expect(selection.selectedIds, [ids[0]]);

    await tester.tap(find.text('Glass River'));
    await settle(tester);
    expect(containerOf(tester).read(songSelectionProvider).selectedIds, [ids[0], ids[1]]);
    expect(tester.takeException(), isNull);
    await closeDatabase(tester, db);
  });

  testWidgets('the In-list Undo strip sits where the deleted song was', (tester) async {
    usePhoneWindow(tester);
    final playlistId = await seedPlaylist(tester, [0, 1, 0]);
    // Éclair de lune was the third song before it was deleted.
    final undo = inListUndoFor(('playlist', playlistId), [ids[0], ids[1], ids[2], ids[0]], ids[2]);
    await tester.pumpWidget(
      pageApp(db, PlaylistPage(playlistId: playlistId), overrides: [showInListUndo(undo)]),
    );
    await settle(tester);
    expect(itemsInOrder(['Paper Lanterns', 'Glass River']), [
      'Paper Lanterns',
      'Glass River',
      'strip',
      'Paper Lanterns',
    ]);
    await closeDatabase(tester, db);
  });

  testWidgets('Favourites ⋮ › Delete from phone passes the Favourites list', (tester) async {
    usePhoneWindow(tester);
    deletes = DeleteRecorder();
    await tester.runAsync(() async {
      (db, ids) = await seededDatabase();
      await FavouritesRepository(db, systemClock).addFavourite(ids[1]);
    });
    await tester.pumpWidget(pageApp(db, const FavouritesPage(), overrides: [deletes.override]));
    await settle(tester);
    // One count only (R2-E07): the list header's.
    expect(find.text('1 song here'), findsOneWidget);
    expect(find.text('1 song'), findsNothing);
    await tester.tap(find.byTooltip('More for Glass River'));
    await settle(tester);
    expect(openMenuLabels().last, 'Delete from phone');
    await tester.tap(find.text('Delete from phone'));
    await settle(tester);
    expect(deletes.calls, [
      '${[ids[1]]} place:favourites ${[ids[1]]}',
    ]);
    await closeDatabase(tester, db);
  });
}
