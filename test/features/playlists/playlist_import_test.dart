import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/clock.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/playlist_import/playlist_file_parser.dart';
import 'package:music_player/data/playlist_import/playlist_import_result.dart';
import 'package:music_player/data/playlist_import/playlist_importer.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/playlist_repository.dart';
import 'package:music_player/features/playlists/import/playlist_file_picker.dart';
import 'package:music_player/features/playlists/import/playlist_import_sheet.dart';
import 'package:music_player/features/playlists/playlists_page.dart';

import '../../core/ui_test_kit.dart';
import 'playlist_test_kit.dart';

/// Hands over one made-up file, or nothing (the picker closed).
class FakePlaylistFilePicker implements PlaylistFilePicker {
  FakePlaylistFilePicker(this.file);
  PickedPlaylistFile? file;
  int pickCount = 0;

  /// So many times Android's picker itself fails.
  int failures = 0;

  @override
  Future<PickedPlaylistFile?> pick() async {
    pickCount++;
    if (failures-- > 0) throw PlatformException(code: 'unknown_path');
    return file;
  }
}

PickedPlaylistFile madeUpFile(String name, String text) =>
    (name: name, readBytes: () async => utf8.encode(text));

/// Two songs of [madeUpSongs] (one listed twice) and one that is not on the phone.
const roadTripFile =
    '#EXTM3U\n'
    '#EXTINF:180,Made-Up Band - Paper Lanterns\n'
    '../Test/song 1.mp3\n'
    '#EXTINF:240,Nobody - Not Here\n'
    '/storage/0F0F-1234/Music/Test/Not Here.mp3\n'
    '#EXTINF:184,The Placeholders - Sunday Static\n'
    'C:\\Music\\Test\\song 5.mp3\n'
    '../Test/song 1.mp3\n';

const _missingEntry = PlaylistFileEntry(
  location: '/storage/0F0F-1234/Music/Test/Not Here.mp3',
  displayName: 'Nobody - Not Here',
  durationSeconds: 240,
);

void main() {
  setUpAll(loadAppFonts);

  group('result sheet', () {
    final results = <String, PlaylistImportResult>{
      'imported with a missing song and a name clash': const PlaylistImportDone(
        playlistId: 1,
        playlistName: 'Night drive 2',
        songCount: 2,
        baseName: 'Night drive',
        lineCount: 4,
        missing: [_missingEntry],
      ),
      'nothing imported': const PlaylistImportNothingFound(
        baseName: 'Spare phone',
        lineCount: 1,
        missing: [_missingEntry],
      ),
      'unreadable': const PlaylistImportUnreadable(fileName: 'Gym mix.m3u8'),
    };

    Future<void> open(WidgetTester tester, PlaylistImportResult result, variant) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        themedApp(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showPlaylistImportSheet(context, result),
              child: const Text('open'),
            ),
          ),
          brightness: variant.brightness,
          textScale: variant.textScale,
          disableAnimations: true,
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    for (final variant in themeVariants) {
      for (final MapEntry(key: name, value: result) in results.entries) {
        testWidgets('$name (${variant.name})', (tester) async {
          await open(tester, result, variant);
          switch (result) {
            case PlaylistImportDone():
              expect(find.text('Imported “Night drive 2”'), findsOneWidget);
              expect(find.text('3 of 4 songs found. 1 song not on this phone.'), findsOneWidget);
              expect(
                find.text(
                  'You already have a playlist called “Night drive”, so this one is “Night drive 2”.',
                ),
                findsOneWidget,
              );
              expect(find.text('Rename'), findsOneWidget);
              expect(find.text('Not on this phone'), findsOneWidget);
              expect(find.text('Nobody - Not Here'), findsOneWidget);
              expect(find.text(_missingEntry.location), findsOneWidget);
              expect(
                find.text(
                  'It is left out of the playlist. Copy it into your Music folder, '
                  'then import the file again.',
                ),
                findsOneWidget,
              );
              expect(find.text('Done'), findsOneWidget);
              expect(find.text('Open playlist'), findsOneWidget);
            case PlaylistImportNothingFound():
              expect(find.text('Nothing imported'), findsOneWidget);
              expect(
                find.text('The only song in “Spare phone” is not on this phone.'),
                findsOneWidget,
              );
              expect(
                find.text('Copy it into your Music folder, then import the file again.'),
                findsOneWidget,
              );
              expect(find.text('OK'), findsOneWidget);
              expect(find.text('Open playlist'), findsNothing);
            case PlaylistImportUnreadable():
              expect(find.text('Couldn’t read “Gym mix.m3u8”'), findsOneWidget);
              expect(
                find.text('The file may be damaged or empty. No playlist was made.'),
                findsOneWidget,
              );
              expect(find.text('OK'), findsOneWidget);
              expect(find.text('Not on this phone'), findsNothing);
          }
          await expectAccessibleTapTargets(tester);
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('all songs found says so, and shows no list', (tester) async {
      await open(
        tester,
        const PlaylistImportDone(
          playlistId: 1,
          playlistName: 'Night drive',
          songCount: 3,
          baseName: 'Night drive',
          lineCount: 3,
          missing: [],
        ),
        themeVariants.first,
      );
      expect(find.text('3 of 3 songs found. All of them are on this phone.'), findsOneWidget);
      expect(find.text('Not on this phone'), findsNothing);
      expect(find.textContaining('You already have'), findsNothing);
    });
  });

  group('from the Playlists page', () {
    Future<(AppDatabase, List<int>, FakePlaylistFilePicker)> start(
      WidgetTester tester, {
      PickedPlaylistFile? file,
      bool hasRoadTrip = false,
      int failures = 0,
    }) async {
      var failuresLeft = failures;
      usePhoneWindow(tester);
      final (db, songIds) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
      if (hasRoadTrip) {
        await tester.runAsync(() => PlaylistRepository(db, systemClock).create('Night drive'));
      }
      final picker = FakePlaylistFilePicker(file);
      await tester.pumpWidget(
        pageApp(
          db,
          const PlaylistsPage(),
          overrides: [
            playlistFilePickerProvider.overrideWithValue(picker),
            playlistImporterProvider.overrideWith(
              (ref) => PlaylistImporter(
                ref.watch(databaseProvider),
                ref.watch(playlistRepositoryProvider),
                durationToleranceSeconds: 2,
                runInBackground: <R>(FutureOr<R> Function() work) async {
                  if (failuresLeft-- > 0) throw StateError('made-up failure');
                  return work();
                },
              ),
            ),
          ],
        ),
      );
      await settle(tester);
      return (db, songIds, picker);
    }

    Future<void> tapImport(WidgetTester tester) async {
      await tester.tap(find.byTooltip('More options'));
      await settle(tester);
      await tester.tap(find.text('Import playlist'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await settle(tester);
    }

    testWidgets(
      'the menu offers Import playlist even with no playlists; backing out does nothing',
      (tester) async {
        final (db, _, picker) = await start(tester);
        expect(find.text('Export all playlists'), findsNothing);
        await tapImport(tester);
        expect(picker.pickCount, 1);
        expect(find.byType(PlaylistImportSheet), findsNothing);
        await closeDatabase(tester, db);
      },
    );

    testWidgets('imports a file, numbers a taken name and opens the new playlist', (tester) async {
      final (db, songIds, _) = await start(
        tester,
        file: madeUpFile('Night drive.m3u8', roadTripFile),
        hasRoadTrip: true,
      );
      await tapImport(tester);
      expect(find.text('Imported “Night drive 2”'), findsOneWidget);
      expect(find.text('3 of 4 songs found. 1 song not on this phone.'), findsOneWidget);
      expect(find.text('Nobody - Not Here'), findsOneWidget);

      final entries = await tester.runAsync(() async {
        final repo = PlaylistRepository(db, systemClock);
        final created = (await repo.watchPlaylists().first).firstWhere(
          (p) => p.playlist.name == 'Night drive 2',
        );
        return repo.entries(created.playlist.id);
      });
      expect(entries!.map((e) => e.songId), [songIds[0], songIds[4], songIds[0]]);

      await tester.tap(find.text('Open playlist'));
      await settle(tester);
      expect(find.byType(PlaylistImportSheet), findsNothing);
      expect(find.text('Night drive 2'), findsWidgets);
      expect(find.text('Paper Lanterns'), findsNWidgets(2), reason: 'the file lists it twice');
      await closeDatabase(tester, db);
    });

    testWidgets('after a failure, Try again imports the same file', (tester) async {
      final (db, _, picker) = await start(
        tester,
        file: madeUpFile('Night drive.m3u8', roadTripFile),
        failures: 1,
      );
      await tapImport(tester);
      expect(find.text('Couldn’t import the playlist.'), findsOneWidget);
      await tester.tap(find.text('Try again'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await settle(tester);
      expect(find.text('Imported “Night drive”'), findsOneWidget);
      expect(picker.pickCount, 1);
      await closeDatabase(tester, db);
    });

    testWidgets('when the picker itself fails, Try again opens it again', (tester) async {
      final (db, _, picker) = await start(
        tester,
        file: madeUpFile('Night drive.m3u8', roadTripFile),
      );
      picker.failures = 1;
      await tapImport(tester);
      expect(find.text('Couldn’t import the playlist.'), findsOneWidget);
      await tester.tap(find.text('Try again'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await settle(tester);
      expect(find.text('Imported “Night drive”'), findsOneWidget);
      expect(picker.pickCount, 2);
      await closeDatabase(tester, db);
    });

    testWidgets('a file named like the built-in Favourites becomes "Favourites 2"', (tester) async {
      final (db, _, _) = await start(tester, file: madeUpFile('favourites.m3u8', roadTripFile));
      await tapImport(tester);
      expect(find.text('Imported “favourites 2”'), findsOneWidget);
      await closeDatabase(tester, db);
    });

    testWidgets('Rename opens the name sheet and renames the new playlist', (tester) async {
      final (db, _, _) = await start(
        tester,
        file: madeUpFile('Night drive.m3u8', roadTripFile),
        hasRoadTrip: true,
      );
      await tapImport(tester);
      await tester.ensureVisible(find.text('Rename'));
      await tester.tap(find.text('Rename'));
      await settle(tester);
      expect(find.text('Rename playlist'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Summer drive');
      await tester.tap(find.widgetWithText(FilledButton, 'Rename').hitTestable().last);
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await settle(tester);
      final names = await tester.runAsync(() => PlaylistRepository(db, systemClock).allNames());
      expect(names, unorderedEquals(['Night drive', 'Summer drive']));
      await closeDatabase(tester, db);
    });

    testWidgets('a file with no songs on this phone makes no playlist', (tester) async {
      final (db, _, _) = await start(
        tester,
        file: madeUpFile('Spare phone.m3u', 'Elsewhere/Not Here.mp3\n'),
      );
      await tapImport(tester);
      expect(find.text('Nothing imported'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await settle(tester);
      expect(find.byType(PlaylistImportSheet), findsNothing);
      final names = await tester.runAsync(() => PlaylistRepository(db, systemClock).allNames());
      expect(names, isEmpty);
      await closeDatabase(tester, db);
    });
  });
}
