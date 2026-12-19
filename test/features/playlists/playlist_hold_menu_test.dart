import 'dart:math' as math;

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/glass/glass.dart';
import 'package:music_player/core/shuffle/list_source.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/widgets/option_rows.dart';
import 'package:music_player/data/clock.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/repositories/playlist_repository.dart';
import 'package:music_player/features/playlists/playlist_row_gestures.dart';
import 'package:music_player/features/playlists/playlists_actions.dart';
import 'package:music_player/features/playlists/playlists_page.dart';

import '../../core/ui_test_kit.dart';
import 'playlist_test_kit.dart';

typedef _Played = ({List<int> songIds, String? listName});

void main() {
  late List<_Played> played;
  late List<String> exported;

  setUp(() {
    played = [];
    exported = [];
  });

  Future<(AppDatabase, List<int>, int)> openTab(
    WidgetTester tester, {
    List<int> songIndexes = const [2, 0],
    double textScale = 1,
  }) async {
    usePhoneWindow(tester);
    final (db, songIds) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
    final id = await tester.runAsync(() async {
      final playlists = PlaylistRepository(db, systemClock);
      final id = await playlists.create('Road trip');
      await playlists.addSongs(id, [for (final i in songIndexes) songIds[i]]);
      await db
          .into(db.favourites)
          .insert(FavouritesCompanion.insert(songId: Value(songIds[1]), addedAt: DateTime(2026)));
      return id;
    });
    await tester.pumpWidget(
      pageApp(
        db,
        const PlaylistsPage(),
        textScale: textScale,
        overrides: [
          playlistsActionsProvider.overrideWithValue(
            PlaylistsActions(
              onPlaySongs:
                  (ids, {int startIndex = 0, String? listName, ListSource? source, int? listId}) =>
                      played.add((songIds: ids, listName: listName)),
              onExportPlaylist: (_, playlistId) => exported.add('playlist $playlistId'),
              onExportFavourites: (_) => exported.add('favourites'),
            ),
          ),
        ],
      ),
    );
    await settle(tester);
    return (db, songIds, id!);
  }

  Future<void> hold(WidgetTester tester, String text) async {
    final gesture = await tester.startGesture(tester.getCenter(find.text(text)));
    await tester.pump(const Duration(milliseconds: 460));
    await gesture.up();
    await settle(tester);
  }

  testWidgets('a playlist row has no ⋮; holding it offers the four choices', (tester) async {
    final (db, _, id) = await openTab(tester);
    expect(
      find.descendant(of: find.byType(CustomScrollView), matching: find.byIcon(AppIcons.moreVert)),
      findsNothing,
    );
    await hold(tester, 'Road trip');
    for (final label in ['Rename', 'Add songs', 'Export', 'Delete']) {
      expect(find.text(label), findsOneWidget);
    }
    await tester.tap(find.text('Export'));
    await settle(tester);
    expect(exported, ['playlist $id']);
    await closeDatabase(tester, db);
  });

  testWidgets('the menu stands under the row, at its end, wherever it is held', (tester) async {
    final (db, _, _) = await openTab(tester);
    final row = tester.getRect(
      find.ancestor(of: find.text('Road trip'), matching: find.byType(HoldMenu)),
    );
    for (final place in [
      row.centerRight - const Offset(8, 0),
      row.bottomCenter - const Offset(0, 4),
    ]) {
      final gesture = await tester.startGesture(place);
      await tester.pump(const Duration(milliseconds: 460));
      await gesture.up();
      await settle(tester);
      final menu = tester.getRect(find.byType(GlassPane).last);
      expect(menu.top, row.bottom + 6);
      expect(menu.right, math.min(row.right, tester.getSize(find.byType(MaterialApp)).width - 12));
      await tester.tapAt(Offset(menu.center.dx, menu.bottom + 40));
      await settle(tester);
      expect(find.text('Rename'), findsNothing);
    }
    await closeDatabase(tester, db);
  });

  testWidgets('Favourites has only Export', (tester) async {
    final (db, _, _) = await openTab(tester);
    await hold(tester, 'Favourites');
    expect(find.text('Rename'), findsNothing);
    await tester.tap(find.text('Export'));
    await settle(tester);
    expect(exported, ['favourites']);
    await closeDatabase(tester, db);
  });

  testWidgets('a tap on the cover plays in order; an empty playlist says so', (tester) async {
    final (db, songIds, _) = await openTab(tester);
    await tester.tap(find.bySemanticsLabel('Play Road trip'));
    await settle(tester);
    expect(played.single.songIds, [songIds[2], songIds[0]]);
    expect(played.single.listName, 'Road trip');
    expect(find.text('Playing “Road trip”'), findsOneWidget);
    await closeDatabase(tester, db);
  });

  testWidgets('an empty playlist says so when played or exported', (tester) async {
    final (db, _, _) = await openTab(tester, songIndexes: const []);
    await tester.tap(find.bySemanticsLabel('Play Road trip'));
    await settle(tester);
    expect(find.text('No songs in “Road trip” yet'), findsOneWidget);
    await hold(tester, 'Road trip');
    await tester.tap(find.text('Export'));
    await settle(tester);
    expect([...played, ...exported], isEmpty);
    await closeDatabase(tester, db);
  });

  for (final textScale in [1.0, 2.0]) {
    testWidgets('Add songs: search, pick, what is in stays in (text ×$textScale)', (tester) async {
      final (db, _, _) = await openTab(tester, textScale: textScale);
      await hold(tester, 'Road trip');
      await tester.tap(find.text('Add songs'));
      await settle(tester);
      expect(find.text('Add songs to “Road trip”'), findsOneWidget);
      expect(find.text('2 songs in it now'), findsOneWidget);
      expect(find.text('Pick songs to add'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'glass');
      await settle(tester);
      expect(find.text('Sunday Static'), findsNothing);
      await tester.tap(find.text('Glass River'));
      await settle(tester);
      expect(find.text('Add 1 song'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'zzz');
      await settle(tester);
      expect(find.text('No songs match “zzz”.'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await closeDatabase(tester, db);
    });
  }

  testWidgets('Add songs: a long title stays on one line, rows 66 apart', (tester) async {
    final (db, songIds, _) = await openTab(tester);
    const longTitle = 'A made-up title that goes on and on, far past the end of any row on a phone';
    await tester.runAsync(
      () => (db.update(db.songs)..where((song) => song.id.equals(songIds[0]))).write(
        const SongsCompanion(title: Value(longTitle), artist: Value(longTitle)),
      ),
    );
    await hold(tester, 'Road trip');
    await tester.tap(find.text('Add songs'));
    await settle(tester);
    final tops = [
      for (final row in find.byType(OptionRow).evaluate())
        tester.getTopLeft(find.byWidget(row.widget)).dy,
    ]..sort();
    expect(tops, hasLength(madeUpSongs.length));
    for (var i = 1; i < tops.length; i++) {
      expect(tops[i] - tops[i - 1], 66);
    }
    await closeDatabase(tester, db);
  });
}
