import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/action_rows.dart';
import 'package:music_player/core/widgets/option_rows.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/data/clock.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/repositories/favourites_repository.dart';
import 'package:music_player/data/repositories/playlist_repository.dart';
import 'package:music_player/features/playlists/add_to_playlist_sheet.dart';
import 'package:music_player/features/playlists/add_to_playlist_words.dart';

import '../../core/ui_test_kit.dart';
import 'playlist_test_kit.dart';

/// The Add to playlist sheet, for one song and for several. The made-up songs are
/// "Paper Lanterns", "Glass River", "Éclair de lune", ... from [madeUpSongs].
void main() {
  setUpAll(loadAppFonts);

  /// What the sheet last answered: whether songs were added.
  bool? isAdded;

  /// Seeds the database with [setUp] run on it, then shows a button that opens the sheet for
  /// the first [count] songs.
  Future<(AppDatabase, List<int>)> open(
    WidgetTester tester, {
    required int count,
    Future<void> Function(PlaylistRepository, FavouritesRepository, List<int>)? setUp,
    Brightness brightness = Brightness.light,
    double textScale = 1,
  }) async {
    usePhoneWindow(tester);
    isAdded = null;
    final (db, songIds) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
    if (setUp != null) {
      await tester.runAsync(
        () => setUp(
          PlaylistRepository(db, systemClock),
          FavouritesRepository(db, systemClock),
          songIds,
        ),
      );
    }
    final picked = songIds.take(count).toList();
    await tester.pumpWidget(
      pageApp(
        db,
        Builder(
          builder: (context) => TextButton(
            onPressed: () async => isAdded = await showAddSongsToPlaylistSheet(
              context,
              songIds: picked,
              songTitles: [for (var i = 0; i < count; i++) madeUpSongs[i].title],
            ),
            child: const Text('open'),
          ),
        ),
        brightness: brightness,
        textScale: textScale,
      ),
    );
    await tester.tap(find.text('open'));
    await settle(tester);
    await settle(tester);
    return (db, songIds);
  }

  /// Taps [text] and lets the real database write finish.
  Future<void> tapAndWrite(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
    await settle(tester);
  }

  Future<List<int>> entriesOf(WidgetTester tester, AppDatabase db, String name) async =>
      (await tester.runAsync(() async {
        final repo = PlaylistRepository(db, systemClock);
        final playlist = (await db.playlistQueries.allPlaylists()).firstWhere(
          (p) => p.name == name,
        );
        return [for (final e in await repo.entries(playlist.id)) e.songId];
      }))!;

  Future<List<int>> favouritesOf(WidgetTester tester, AppDatabase db) async => (await tester
      .runAsync(() => FavouritesRepository(db, systemClock).watchFavouriteSongIds().first))!;

  /// Ticks or unticks the row [name].
  Future<void> tick(WidgetTester tester, String name) async {
    await tester.tap(find.text(name));
    await tester.pump();
  }

  VoidCallback? buttonAction(WidgetTester tester, String label) =>
      tester.widget<PillButton>(find.widgetWithText(PillButton, label)).onPressed;

  test(
    'long titles are cut before "and N more", so the count always shows (design review B06)',
    () {
      const long = 'An Extremely Long Made Up Song Title That Goes On';
      expect(addManyShortTitle(long), 'An Extremely Long Made…');
      expect(addManyShortTitle(long).characters.length, lessThanOrEqualTo(addManyTitleMaxChars));
      expect(addManyShortTitle('Paper Lanterns'), 'Paper Lanterns');
    },
  );

  group('one song', () {
    for (final variant in themeVariants) {
      testWidgets('ticks the lists it is in (${variant.name})', (tester) async {
        final (db, _) = await open(
          tester,
          count: 1,
          brightness: variant.brightness,
          textScale: variant.textScale,
          setUp: (playlists, favourites, ids) async {
            await playlists.addSongs(await playlists.create('Alpha'), [ids[0], ids[1]]);
            await playlists.create('Beta');
            await favourites.addFavourite(ids[3]);
          },
        );
        expect(find.text('Add to playlist'), findsOneWidget);
        expect(find.text('Paper Lanterns'), findsOneWidget);
        expect(find.text('Name it, then this song goes in first'), findsOneWidget);
        expect(find.text('1 song'), findsOneWidget);
        expect(find.text('2 songs · Already in'), findsOneWidget);
        expect(buttonAction(tester, 'Pick a playlist'), isNull);
        expect(
          tester.getSemantics(find.text('Alpha')),
          isSemantics(hasCheckedState: true, isChecked: true, hasTapAction: true),
        );
        expect(
          tester.getSemantics(find.text('Beta')),
          isSemantics(hasCheckedState: true, isChecked: false, hasTapAction: true),
        );
        await expectAccessibleTapTargets(tester);
        expect(tester.takeException(), isNull);
        await closeDatabase(tester, db);
      });
    }

    testWidgets('the button says what it will do; ticking back is no change', (tester) async {
      final (db, _) = await open(
        tester,
        count: 1,
        setUp: (playlists, _, ids) async {
          await playlists.addSongs(await playlists.create('Alpha'), [ids[0]]);
          await playlists.create('Beta');
        },
      );
      await tick(tester, 'Beta');
      expect(buttonAction(tester, 'Add to 1 playlist'), isNotNull);
      await tick(tester, 'Favourites');
      expect(find.text('Add to 2 playlists'), findsOneWidget);
      await tick(tester, 'Alpha');
      expect(find.text('Save changes'), findsOneWidget);
      await tick(tester, 'Favourites');
      await tick(tester, 'Beta');
      expect(find.text('Remove from 1 playlist'), findsOneWidget);
      await tick(tester, 'Alpha');
      expect(buttonAction(tester, 'Pick a playlist'), isNull);
      await closeDatabase(tester, db);
    });

    testWidgets('closing the sheet changes nothing', (tester) async {
      final (db, _) = await open(
        tester,
        count: 1,
        setUp: (playlists, _, _) async => playlists.create('Beta'),
      );
      await tick(tester, 'Beta');
      await tick(tester, 'Favourites');
      await tester.binding.handlePopRoute();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
      await settle(tester);
      expect(isAdded, isFalse);
      expect(await entriesOf(tester, db, 'Beta'), isEmpty);
      expect(await favouritesOf(tester, db), isEmpty);
      expect(find.text('Undo'), findsNothing);
      await closeDatabase(tester, db);
    });

    testWidgets('adds and takes out in one save; Undo puts the song back in its old places', (
      tester,
    ) async {
      final (db, ids) = await open(
        tester,
        count: 1,
        setUp: (playlists, _, ids) async {
          await playlists.addSongs(await playlists.create('Alpha'), [
            ids[1],
            ids[0],
            ids[2],
            ids[0],
            ids[3],
          ]);
          await playlists.addSongs(await playlists.create('Beta'), [ids[4]]);
        },
      );
      await tick(tester, 'Beta');
      await tick(tester, 'Alpha');
      await tapAndWrite(tester, 'Save changes');
      expect(find.text('Added to “Beta” · Removed from “Alpha”'), findsOneWidget);
      expect(isAdded, isTrue);
      expect(await entriesOf(tester, db, 'Alpha'), [ids[1], ids[2], ids[3]]);
      expect(await entriesOf(tester, db, 'Beta'), [ids[4], ids[0]]);

      await tapAndWrite(tester, 'Undo');
      expect(await entriesOf(tester, db, 'Alpha'), [ids[1], ids[0], ids[2], ids[0], ids[3]]);
      expect(await entriesOf(tester, db, 'Beta'), [ids[4]]);
      await closeDatabase(tester, db);
    });

    testWidgets('taking it out of Favourites is no adding; Undo gives its old place back', (
      tester,
    ) async {
      final (db, ids) = await open(
        tester,
        count: 1,
        setUp: (_, favourites, ids) async {
          await favourites.putBack(ids[0], DateTime(2026, 3));
          await favourites.putBack(ids[1], DateTime(2026, 4));
        },
      );
      await tick(tester, 'Favourites');
      await tapAndWrite(tester, 'Remove from 1 playlist');
      expect(find.text('Removed from Favourites'), findsOneWidget);
      expect(isAdded, isFalse);
      expect(await favouritesOf(tester, db), [ids[1]]);
      await tapAndWrite(tester, 'Undo');
      expect(await favouritesOf(tester, db), [ids[1], ids[0]], reason: 'newest first');
      await closeDatabase(tester, db);
    });

    testWidgets('two lists are named, three are counted', (tester) async {
      final (db, _) = await open(
        tester,
        count: 1,
        setUp: (playlists, _, _) async {
          await playlists.create('Alpha');
          await playlists.create('Beta');
        },
      );
      await tick(tester, 'Beta');
      await tick(tester, 'Alpha');
      await tapAndWrite(tester, 'Add to 2 playlists');
      expect(find.text('Added to “Beta” and “Alpha”'), findsOneWidget);
      await tapAndWrite(tester, 'Undo');
      await tester.tap(find.text('open'));
      await settle(tester);
      await settle(tester);
      for (final name in ['Beta', 'Alpha', 'Favourites']) {
        await tick(tester, name);
      }
      await tapAndWrite(tester, 'Add to 3 playlists');
      expect(find.text('Added to 3 playlists'), findsOneWidget);
      await closeDatabase(tester, db);
    });

    testWidgets('New playlist saves the ticks too; Undo takes the new playlist away', (
      tester,
    ) async {
      final (db, ids) = await open(
        tester,
        count: 1,
        setUp: (playlists, _, _) async => playlists.create('Beta'),
      );
      await tick(tester, 'Beta');
      await tester.tap(find.text('New playlist'));
      await settle(tester);
      await settle(tester);
      expect(find.text('“Paper Lanterns” goes in first.'), findsOneWidget);
      await tapAndWrite(tester, 'Create');
      expect(find.text('Added to “New playlist” and “Beta”'), findsOneWidget);
      expect(isAdded, isTrue);
      expect(await entriesOf(tester, db, 'New playlist'), [ids[0]]);
      expect(await entriesOf(tester, db, 'Beta'), [ids[0]]);

      await tapAndWrite(tester, 'Undo');
      final names = await tester.runAsync(PlaylistRepository(db, systemClock).allNames);
      expect(names, ['Beta']);
      expect(await entriesOf(tester, db, 'Beta'), isEmpty);
      await closeDatabase(tester, db);
    });

    testWidgets('no playlists yet: New playlist, Favourites and the button', (tester) async {
      final (db, _) = await open(tester, count: 1);
      // New playlist is an action, a dashed row above the card; Favourites is the only row.
      expect(find.byType(ActionRowButton), findsOneWidget);
      expect(find.byType(OptionRow), findsOneWidget);
      expect(buttonAction(tester, 'Pick a playlist'), isNull);
      await closeDatabase(tester, db);
    });
  });

  group('several songs', () {
    testWidgets('two songs: the title counts them and the subtitle names both', (tester) async {
      final (db, _) = await open(tester, count: 2);
      expect(find.text('Add 2 songs to…'), findsOneWidget);
      expect(find.text('Paper Lanterns, Glass River'), findsOneWidget);
      expect(find.text('Name it, then these 2 songs go in first'), findsOneWidget);
      await closeDatabase(tester, db);
    });

    for (final variant in themeVariants) {
      testWidgets('each list says how many it already holds (${variant.name})', (tester) async {
        final (db, _) = await open(
          tester,
          count: 3,
          brightness: variant.brightness,
          textScale: variant.textScale,
          setUp: (playlists, favourites, ids) async {
            await playlists.addSongs(await playlists.create('Alpha'), [ids[2], ids[0], ids[1]]);
            await playlists.addSongs(await playlists.create('Beta'), [ids[1], ids[4]]);
            await playlists.create('Empty one');
            await favourites.addFavourite(ids[3]);
          },
        );
        expect(find.text('Add 3 songs to…'), findsOneWidget);
        expect(find.text('Paper Lanterns, Glass River and 1 more'), findsOneWidget);
        expect(find.text('3 songs · All 3 already in'), findsOneWidget);
        expect(find.text('2 songs · 1 of 3 already in'), findsOneWidget);
        expect(find.text('No songs yet'), findsOneWidget);
        // Favourites holds one song, but not one of the picked ones.
        expect(find.text('1 song'), findsOneWidget);
        // Songs are never taken out here, so a list that holds them all is off.
        expect(
          tester.getSemantics(find.text('Alpha')),
          isSemantics(
            hasCheckedState: true,
            isChecked: true,
            hasEnabledState: true,
            isEnabled: false,
            hasTapAction: false,
          ),
        );
        expect(
          tester.getSemantics(find.text('Beta')),
          isSemantics(hasCheckedState: true, isChecked: false, isCheckStateMixed: true),
        );
        expect(
          tester.getSemantics(find.text('Empty one')),
          isSemantics(hasCheckedState: true, isChecked: false, isCheckStateMixed: false),
        );
        await expectAccessibleTapTargets(tester);
        expect(tester.takeException(), isNull);
        await closeDatabase(tester, db);
      });
    }

    testWidgets('a playlist gets only the missing songs, in order; Undo takes just those out', (
      tester,
    ) async {
      final (db, ids) = await open(
        tester,
        count: 3,
        setUp: (playlists, _, ids) async =>
            playlists.addSongs(await playlists.create('Beta'), [ids[4], ids[1]]),
      );
      await tick(tester, 'Beta');
      await tapAndWrite(tester, 'Add to 1 playlist');
      expect(await entriesOf(tester, db, 'Beta'), [ids[4], ids[1], ids[0], ids[2]]);
      expect(find.text('Added 2 songs to “Beta” · 1 already in'), findsOneWidget);
      await tapAndWrite(tester, 'Undo');
      expect(await entriesOf(tester, db, 'Beta'), [ids[4], ids[1]]);
      await closeDatabase(tester, db);
    });

    testWidgets('Favourites and a playlist together; Undo unfavourites only the new ones', (
      tester,
    ) async {
      final (db, ids) = await open(
        tester,
        count: 3,
        setUp: (playlists, favourites, ids) async {
          await favourites.addFavourite(ids[1]);
          await playlists.create('Beta');
        },
      );
      await tick(tester, 'Favourites');
      await tick(tester, 'Beta');
      await tapAndWrite(tester, 'Add to 2 playlists');
      expect(find.text('Added to Favourites and “Beta”'), findsOneWidget);
      expect((await favouritesOf(tester, db)).toSet(), {ids[0], ids[1], ids[2]});
      await tapAndWrite(tester, 'Undo');
      expect(await favouritesOf(tester, db), [ids[1]]);
      expect(await entriesOf(tester, db, 'Beta'), isEmpty);
      await closeDatabase(tester, db);
    });

    testWidgets('a new playlist and a list with some of the songs: no number either', (
      tester,
    ) async {
      final (db, _) = await open(
        tester,
        count: 3,
        setUp: (playlists, favourites, ids) => favourites.addFavourite(ids[1]),
      );
      await tick(tester, 'Favourites');
      await tester.tap(find.text('New playlist'));
      await settle(tester);
      await settle(tester);
      await tapAndWrite(tester, 'Create');
      expect(find.text('Added to “New playlist” and Favourites'), findsOneWidget);
      await closeDatabase(tester, db);
    });

    testWidgets('New playlist gets every song in order', (tester) async {
      final (db, ids) = await open(tester, count: 3);
      await tester.tap(find.text('New playlist'));
      await settle(tester);
      await settle(tester);
      expect(find.text('The 3 songs you picked go in first.'), findsOneWidget);
      await tapAndWrite(tester, 'Create');
      expect(await entriesOf(tester, db, 'New playlist'), [ids[0], ids[1], ids[2]]);
      expect(find.text('Added 3 songs to “New playlist”'), findsOneWidget);
      await closeDatabase(tester, db);
    });
  });
}
