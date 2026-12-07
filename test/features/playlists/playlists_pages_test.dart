import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/repositories/favourites_repository.dart';
import 'package:music_player/data/repositories/playlist_repository.dart';
import 'package:music_player/data/clock.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/core/widgets/tab_page_scaffold.dart';
import 'package:music_player/features/playlists/add_to_playlist_sheet.dart';
import 'package:music_player/features/playlists/playlist_page.dart';
import 'package:music_player/features/playlists/playlists_actions.dart';
import 'package:music_player/features/playlists/playlists_page.dart';
import 'package:music_player/features/playlists/smart/cover_stack.dart';

import '../../core/ui_test_kit.dart';
import 'playlist_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  // Drift writes made while the page listens never finish inside the widget test's fake clock,
  // so every test seeds its data before the page opens.
  testWidgets('Playlists page with no playlists', (tester) async {
    usePhoneWindow(tester);
    final (db, _) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
    await tester.pumpWidget(pageApp(db, const PlaylistsPage()));
    await settle(tester);
    expect(find.text('No playlists yet. Tap New playlist to make one.'), findsOneWidget);
    await expectAccessibleTapTargets(tester);
    await closeDatabase(tester, db);
  });

  for (final variant in themeVariants) {
    testWidgets('Playlists page with a playlist (${variant.name})', (tester) async {
      usePhoneWindow(tester);
      final (db, songIds) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
      await tester.runAsync(() async {
        final repo = PlaylistRepository(db, systemClock);
        final id = await repo.create('Road trip');
        await repo.addSongs(id, [songIds[0], songIds[1]]);
      });
      await tester.pumpWidget(
        pageApp(
          db,
          const PlaylistsPage(),
          brightness: variant.brightness,
          textScale: variant.textScale,
        ),
      );
      await settle(tester);
      expect(find.text('Favourites'), findsWidgets);
      expect(find.text('Road trip'), findsOneWidget);
      // Design M5: songs and length, with a stack of the first two covers.
      expect(find.text('2 songs · 6 min'), findsOneWidget);
      expect(find.byType(CoverStack), findsOneWidget);
      await expectAccessibleTapTargets(tester);
      expect(tester.takeException(), isNull);
      await closeDatabase(tester, db);
    });
  }

  testWidgets('New playlist sheet refuses a blank name, then creates', (tester) async {
    usePhoneWindow(tester);
    final (db, _) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
    await tester.pumpWidget(pageApp(db, const PlaylistsPage()));
    await settle(tester);
    await tester.tap(find.text('New playlist'));
    await settle(tester);
    expect(find.text('Rename playlist'), findsNothing);
    await tester.enterText(find.byType(TextField), '   ');
    await tester.tap(find.text('Create'));
    await tester.pump();
    expect(find.text('Type a name first.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Road trip');
    await tester.tap(find.text('Create'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await settle(tester);
    expect(find.text('Created “Road trip”'), findsOneWidget);
    await closeDatabase(tester, db);
  });

  testWidgets('New playlist and Rename refuse a name already in use', (tester) async {
    usePhoneWindow(tester);
    final (db, _) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
    await tester.runAsync(() async {
      final repo = PlaylistRepository(db, systemClock);
      await repo.create('Road trip');
      await repo.create('Gym');
    });
    await tester.pumpWidget(pageApp(db, const PlaylistsPage()));
    await settle(tester);

    PillButton button(String label) =>
        tester.widget<PillButton>(find.widgetWithText(PillButton, label));

    await tester.tap(find.text('New playlist'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), '  ROAD TRIP ');
    await tester.pump();
    // The message quotes the existing playlist's name, not what was typed.
    expect(find.text('You already have a playlist called “Road trip”.'), findsOneWidget);
    expect(button('Create').onPressed, isNull, reason: 'Create is off');
    await tester.enterText(find.byType(TextField), 'Road trip 2');
    await tester.pump();
    expect(find.textContaining('You already have'), findsNothing);
    expect(button('Create').onPressed, isNotNull);
    // The built-in Favourites list's name is taken too.
    await tester.enterText(find.byType(TextField), 'favourites ');
    await tester.pump();
    expect(find.text('You already have a playlist called “Favourites”.'), findsOneWidget);
    expect(button('Create').onPressed, isNull);
    await tester.tap(find.text('Cancel'));
    await settle(tester);

    // Rename: the playlist's own name (any case) is fine; another playlist's is not.
    await tester.tap(find.byTooltip('More for Gym'));
    await settle(tester);
    await tester.tap(find.text('Rename'));
    await settle(tester);
    expect(button('Rename').onPressed, isNotNull);
    await tester.enterText(find.byType(TextField), 'GYM');
    await tester.pump();
    expect(button('Rename').onPressed, isNotNull);
    await tester.enterText(find.byType(TextField), 'road trip');
    await tester.pump();
    expect(find.text('You already have a playlist called “Road trip”.'), findsOneWidget);
    expect(button('Rename').onPressed, isNull);
    await tester.enterText(find.byType(TextField), 'FAVOURITES');
    await tester.pump();
    expect(find.text('You already have a playlist called “Favourites”.'), findsOneWidget);
    expect(button('Rename').onPressed, isNull);
    await closeDatabase(tester, db);
  });

  for (final variant in themeVariants) {
    testWidgets('playlist page and Edit order (${variant.name})', (tester) async {
      usePhoneWindow(tester);
      final (db, songIds) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
      final id = await tester.runAsync(() async {
        final repo = PlaylistRepository(db, systemClock);
        final id = await repo.create('Road trip');
        await repo.addSongs(id, [songIds[0], songIds[3]]);
        return id;
      });
      await tester.pumpWidget(
        pageApp(
          db,
          PlaylistPage(playlistId: id!, startEditing: true),
          brightness: variant.brightness,
          textScale: variant.textScale,
        ),
      );
      await settle(tester);
      expect(find.text('Move or remove songs'), findsOneWidget);
      expect(find.byTooltip('Move Paper Lanterns down'), findsOneWidget);
      // Each edit row shows the artist under the title (design `.pl-edit-row`).
      expect(find.text('Made-Up Band'), findsWidgets);
      expect(
        find.text('2 songs · 6 min'),
        findsOneWidget,
        reason: 'the line under the title stays',
      );
      await expectAccessibleTapTargets(tester);
      expect(tester.takeException(), isNull);
      await closeDatabase(tester, db);
    });
  }

  testWidgets(
    'a playlist page shows count and length under the title, and "songs here" in the bar',
    (tester) async {
      usePhoneWindow(tester);
      final (db, songIds) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
      final id = await tester.runAsync(() async {
        final repo = PlaylistRepository(db, systemClock);
        final id = await repo.create('Road trip');
        await repo.addSongs(id, [songIds[0], songIds[3]]);
        return id;
      });
      await tester.pumpWidget(pageApp(db, PlaylistPage(playlistId: id!)));
      await settle(tester);
      expect(find.text('2 songs · 6 min'), findsOneWidget);
      expect(find.text('2 songs here'), findsOneWidget);
      // The line under the title sits 6 under the title's text and 18 above the bar.
      final title = tester.getRect(
        find.descendant(of: find.byType(LargePageTitle), matching: find.text('Road trip')),
      );
      final subtitle = tester.getRect(find.text('2 songs · 6 min'));
      expect(subtitle.top - title.bottom, moreOrLessEquals(6, epsilon: 0.5));
      // The bar: ⋮, then Play at the end (user decision 2026-12-06), Play small (40 high).
      final play = find.widgetWithText(PillButton, 'Play');
      expect(tester.widget<PillButton>(play).isSmall, isTrue);
      expect(
        tester.getCenter(find.byTooltip('More for Road trip')).dx,
        lessThan(tester.getCenter(play).dx),
      );
      await closeDatabase(tester, db);
    },
  );

  testWidgets('a playlist page song ⋮ has Edit tags, as the Library has (R3-B05)', (tester) async {
    usePhoneWindow(tester);
    final (db, songIds) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
    final id = await tester.runAsync(() async {
      final repo = PlaylistRepository(db, systemClock);
      final id = await repo.create('Road trip');
      await repo.addSongs(id, [songIds[0], songIds[3]]);
      return id;
    });
    final edited = <List<int>>[];
    await tester.pumpWidget(
      pageApp(
        db,
        PlaylistPage(playlistId: id!),
        overrides: [
          playlistsActionsProvider.overrideWithValue(
            PlaylistsActions(onEditTags: (context, ids) => edited.add(ids)),
          ),
        ],
      ),
    );
    await settle(tester);
    await tester.tap(find.byTooltip('More for Paper Lanterns'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit tags'));
    await tester.pumpAndSettle();
    expect(edited, [
      [songIds[0]],
    ]);
    await closeDatabase(tester, db);
  });

  testWidgets('the Favourites row shows its count, or the hint while empty', (tester) async {
    usePhoneWindow(tester);
    final (db, songIds) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
    await tester.pumpWidget(pageApp(db, const PlaylistsPage()));
    await settle(tester);
    expect(find.text('Liked songs · tap the heart on any song'), findsOneWidget);
    await tester.runAsync(() => FavouritesRepository(db, systemClock).addFavourite(songIds[0]));
    await settle(tester);
    expect(find.text('1 song'), findsOneWidget);
    expect(find.text('Liked songs · tap the heart on any song'), findsNothing);
    await closeDatabase(tester, db);
  });

  testWidgets('empty playlist page offers no dead buttons', (tester) async {
    usePhoneWindow(tester);
    final (db, _) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
    final id = await tester.runAsync(() => PlaylistRepository(db, systemClock).create('Gym'));
    await tester.pumpWidget(pageApp(db, PlaylistPage(playlistId: id!)));
    await settle(tester);
    expect(find.text('No songs yet'), findsOneWidget);
    expect(find.text('Your playlist'), findsOneWidget);
    expect(find.text('Empty'), findsOneWidget, reason: 'the bar says Empty and keeps ⋮');
    // The list's own, and the app's: without a page under it, it has a main tab's top bar.
    expect(find.byTooltip('More options'), findsNWidgets(2));
    expect(find.text('Go to your songs'), findsNothing, reason: 'Library is not wired yet');
    await closeDatabase(tester, db);
  });

  testWidgets('empty playlist: "Go to your songs" is a small tonal button with an icon', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final (db, _) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
    final id = await tester.runAsync(() => PlaylistRepository(db, systemClock).create('Gym'));
    var opened = 0;
    await tester.pumpWidget(
      pageApp(
        db,
        PlaylistPage(playlistId: id!),
        overrides: [
          playlistsActionsProvider.overrideWithValue(
            PlaylistsActions(onGoToSongs: (_) => opened++),
          ),
        ],
      ),
    );
    await settle(tester);
    final button = tester.widget<PillButton>(find.widgetWithText(PillButton, 'Go to your songs'));
    expect(button.isSmall, isTrue);
    expect(button.style, PillButtonStyle.tonal);
    expect(button.icon, isNotNull);
    await tester.tap(find.text('Go to your songs'));
    expect(opened, 1);
    await closeDatabase(tester, db);
  });

  testWidgets('Add to playlist sheet lists Favourites and playlists', (tester) async {
    usePhoneWindow(tester);
    final (db, songIds) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
    await tester.runAsync(() => PlaylistRepository(db, systemClock).create('Study'));
    await tester.pumpWidget(
      pageApp(
        db,
        Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                showAddToPlaylistSheet(context, songId: songIds[0], songTitle: 'Paper Lanterns'),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await settle(tester);
    await settle(tester);
    expect(find.text('Add to playlist'), findsOneWidget);
    expect(find.text('Study'), findsOneWidget);
    expect(find.text('Tap a playlist again to take the song out.'), findsOneWidget);
    // Rows have round ticks: none ticked yet, so screen readers hear unchecked checkboxes.
    expect(
      tester.getSemantics(find.text('Study')),
      matchesSemantics(
        label: 'Study\nNo songs yet',
        hasCheckedState: true,
        isChecked: false,
        hasTapAction: true,
        hasFocusAction: true,
        isFocusable: true,
      ),
    );
    await expectAccessibleTapTargets(tester);
    await closeDatabase(tester, db);
  });

  testWidgets('Add to playlist sheet: no "tap again" tip while there are no playlists', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final (db, songIds) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
    await tester.pumpWidget(
      pageApp(
        db,
        Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                showAddToPlaylistSheet(context, songId: songIds[0], songTitle: 'Paper Lanterns'),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await settle(tester);
    await settle(tester);
    expect(find.text('Favourites'), findsOneWidget);
    expect(find.text('Tap a playlist again to take the song out.'), findsNothing);
    await closeDatabase(tester, db);
  });
}
