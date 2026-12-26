import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';

/// Shared setup for the Playlists, Search and Export tests: an in-memory database with
/// made-up songs, and a themed app around a page.

/// Made-up songs (never the owner's): titles, artists and albums for search and export.
final List<({String title, String artist, String album, String folder})>
madeUpSongs = [
  (
    title: 'Paper Lanterns',
    artist: 'Made-Up Band',
    album: 'Night Market',
    folder: 'Music/Test/',
  ),
  (
    title: 'Glass River',
    artist: 'Made-Up Band',
    album: 'Night Market',
    folder: 'Music/Test/',
  ),
  (
    title: 'Éclair de lune',
    artist: 'Orchestre Fictif',
    album: 'Rêves',
    folder: 'Music/Classic/',
  ),
  (title: '夜の散歩', artist: '', album: '', folder: 'Download/'),
  (
    title: 'Sunday Static',
    artist: 'The Placeholders',
    album: 'Lantern Days',
    folder: 'Music/Test/',
  ),
];

/// An in-memory database (or [database]) with [madeUpSongs]; returns it and the song ids in order.
Future<(AppDatabase, List<int>)> seededDatabase([AppDatabase? database]) async {
  final db = database ?? inMemoryDatabase();
  final ids = await seedSongs(db, [
    for (var i = 0; i < madeUpSongs.length; i++)
      scannedSong(
        i + 1,
        title: madeUpSongs[i].title,
        artist: madeUpSongs[i].artist,
        album: madeUpSongs[i].album,
        relativePath: madeUpSongs[i].folder,
        durationMs: 180000 + i * 1000,
      ),
  ]);
  return (db, ids);
}

/// [page] in a themed app with [overrides] on top of the in-memory [db].
Widget pageApp(
  AppDatabase db,
  Widget page, {
  List<dynamic> overrides = const [],
  Brightness brightness = Brightness.light,
  double textScale = 1,
}) => ProviderScope(
  overrides: [databaseProvider.overrideWithValue(db), ...overrides.cast()],
  child: themedApp(
    page,
    brightness: brightness,
    textScale: textScale,
    disableAnimations: true,
  ),
);

/// Lets drift's stream queries, the view models and sheet animations settle.
Future<void> settle(WidgetTester tester) async {
  // Sheets take about 300 ms to slide in, so this covers them too.
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Closes the database and lets drift finish, so no timer is left when the test ends.
Future<void> closeDatabase(WidgetTester tester, AppDatabase db) async {
  await tester.pumpWidget(const SizedBox());
  await db.close();
  await tester.pump(const Duration(milliseconds: 20));
}
