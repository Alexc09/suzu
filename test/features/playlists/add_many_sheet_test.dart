import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/clock.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/repositories/favourites_repository.dart';
import 'package:music_player/data/repositories/playlist_repository.dart';
import 'package:music_player/features/playlists/add_many_sheet.dart';

import '../../core/ui_test_kit.dart';
import 'playlist_test_kit.dart';

/// Add to playlist for several picked songs (selection mode). The made-up songs are
/// "Paper Lanterns", "Glass River", "Éclair de lune", ... from [madeUpSongs].
void main() {
  setUpAll(loadAppFonts);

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
            onPressed: () => showAddSongsToPlaylistSheet(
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

  Future<Set<int>> favouritesOf(WidgetTester tester, AppDatabase db) async =>
      (await tester.runAsync(
        () => FavouritesRepository(db, systemClock).watchFavouriteSongIds().first,
      ))!.toSet();

  test(
    'long titles are cut before "and N more", so the count always shows (design review B06)',
    () {
      const long = 'An Extremely Long Made Up Song Title That Goes On';
      expect(addManyShortTitle(long), 'An Extremely Long Made…');
      expect(addManyShortTitle(long).characters.length, lessThanOrEqualTo(addManyTitleMaxChars));
      expect(addManyShortTitle('Paper Lanterns'), 'Paper Lanterns');
    },
  );

  testWidgets('two songs: the title counts them and the subtitle names both', (tester) async {
    final (db, _) = await open(tester, count: 2);
    expect(find.text('Add 2 songs to…'), findsOneWidget);
    expect(find.text('Paper Lanterns, Glass River'), findsOneWidget);
    expect(find.text('Name it, then these 2 songs go in first'), findsOneWidget);
    expect(find.text('Songs already in a playlist are not added twice.'), findsOneWidget);
    await closeDatabase(tester, db);
  });

  for (final variant in themeVariants) {
    testWidgets('three songs: subtitle, and how many each list already holds (${variant.name})', (
      tester,
    ) async {
      final (db, _) = await open(
        tester,
        count: 3,
        brightness: variant.brightness,
        textScale: variant.textScale,
        setUp: (playlists, favourites, ids) async {
          final roadTrip = await playlists.create('Road trip');
          await playlists.addSongs(roadTrip, [ids[2], ids[0], ids[1]]);
          final study = await playlists.create('Study');
          await playlists.addSongs(study, [ids[1], ids[4]]);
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

      expect(
        tester.getSemantics(find.text('Road trip')),
        isSemantics(hasCheckedState: true, isChecked: true, isCheckStateMixed: false),
      );
      expect(
        tester.getSemantics(find.text('Study')),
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

  testWidgets('tapping a playlist adds only the missing songs in order; Undo takes them out', (
    tester,
  ) async {
    final (db, ids) = await open(
      tester,
      count: 3,
      setUp: (playlists, _, ids) async {
        final study = await playlists.create('Study');
        await playlists.addSongs(study, [ids[4], ids[1]]);
      },
    );
    await tapAndWrite(tester, 'Study');
    expect(find.text('Add 3 songs to…'), findsNothing, reason: 'the sheet closes');
    expect(await entriesOf(tester, db, 'Study'), [ids[4], ids[1], ids[0], ids[2]]);
    expect(find.text('Added 2 songs to Study · 1 already in'), findsOneWidget);

    await tapAndWrite(tester, 'Undo');
    expect(await entriesOf(tester, db, 'Study'), [ids[4], ids[1]]);
    await closeDatabase(tester, db);
  });

  testWidgets('a playlist with none of the songs gets all of them', (tester) async {
    final (db, ids) = await open(
      tester,
      count: 2,
      setUp: (playlists, _, ids) async => playlists.create('Road trip'),
    );
    await tapAndWrite(tester, 'Road trip');
    expect(await entriesOf(tester, db, 'Road trip'), [ids[0], ids[1]]);
    expect(find.text('Added 2 songs to Road trip'), findsOneWidget);
    await closeDatabase(tester, db);
  });

  testWidgets('a playlist holding every song is left alone, with no Undo', (tester) async {
    final (db, ids) = await open(
      tester,
      count: 3,
      setUp: (playlists, _, ids) async {
        final roadTrip = await playlists.create('Road trip');
        await playlists.addSongs(roadTrip, [ids[0], ids[1], ids[2]]);
      },
    );
    await tapAndWrite(tester, 'Road trip');
    expect(await entriesOf(tester, db, 'Road trip'), [ids[0], ids[1], ids[2]]);
    expect(find.text('All 3 songs are already in Road trip'), findsOneWidget);
    expect(find.text('Undo'), findsNothing);
    await closeDatabase(tester, db);
  });

  testWidgets('Favourites: adds the songs not yet favourites; Undo unfavourites just those', (
    tester,
  ) async {
    final (db, ids) = await open(
      tester,
      count: 3,
      setUp: (_, favourites, ids) async {
        await favourites.addFavourite(ids[1]);
        await favourites.addFavourite(ids[4]);
      },
    );
    expect(find.text('2 songs · 1 of 3 already in'), findsOneWidget);
    await tapAndWrite(tester, 'Favourites');
    expect(await favouritesOf(tester, db), {ids[0], ids[1], ids[2], ids[4]});
    expect(find.text('Added 2 songs to Favourites · 1 already in'), findsOneWidget);

    await tapAndWrite(tester, 'Undo');
    expect(await favouritesOf(tester, db), {ids[1], ids[4]});
    await closeDatabase(tester, db);
  });

  testWidgets('New playlist gets every picked song in order', (tester) async {
    final (db, ids) = await open(tester, count: 3);
    await tester.tap(find.text('New playlist'));
    await settle(tester);
    await settle(tester);
    expect(find.text('Create'), findsOneWidget);
    await tapAndWrite(tester, 'Create');
    expect(await entriesOf(tester, db, 'New playlist'), [ids[0], ids[1], ids[2]]);
    expect(find.text('Added 3 songs to New playlist'), findsOneWidget);
    await closeDatabase(tester, db);
  });

  testWidgets('one song opens the one-song sheet', (tester) async {
    final (db, _) = await open(tester, count: 1);
    expect(find.text('Add to playlist'), findsOneWidget);
    expect(find.text('Paper Lanterns'), findsOneWidget);
    expect(find.textContaining('songs to…'), findsNothing);
    await closeDatabase(tester, db);
  });
}
