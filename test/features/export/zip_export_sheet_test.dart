import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/clock.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/repositories/playlist_repository.dart';
import 'package:music_player/features/export/export_choice_sheet.dart';
import 'package:music_player/features/export/export_sources.dart';
import 'package:music_player/features/export/m3u8_builder.dart';
import 'package:music_player/features/export/playlist_file_exporter.dart';
import 'package:music_player/platform/fake_song_zip_service.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/platform/song_zip_service.dart';

import '../../core/ui_test_kit.dart';
import '../playlists/playlist_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  late FakeSongZipService zips;
  late FakePlaylistFileExporter exporter;
  setUp(() {
    zips = FakeSongZipService(sizes: {1: 100000000, 2: 110000000, 3: 5000000, 4: 12000000});
    exporter = FakePlaylistFileExporter();
  });

  /// The choice sheet of a playlist with the songs 1 to 4.
  Future<AppDatabase> openChoice(
    WidgetTester tester, {
    Brightness brightness = Brightness.light,
    double textScale = 1,
    bool isMix = false,
  }) async {
    final (db, songIds) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
    final id = await tester.runAsync(() async {
      final repo = PlaylistRepository(db, systemClock);
      final id = await repo.create('Long drive');
      await repo.addSongs(id, songIds.take(4).toList());
      return id;
    });
    final selection = isMix
        ? ExportSoundMix(title: 'Calm mix', songIds: songIds.take(2).toList())
        : ExportOnePlaylist(id!);
    await tester.pumpWidget(
      pageApp(
        db,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showExportSheet(context, selection),
            child: const Text('open'),
          ),
        ),
        overrides: [
          playlistFileExporterProvider.overrideWithValue(exporter),
          songZipServiceProvider.overrideWithValue(zips),
        ],
        brightness: brightness,
        textScale: textScale,
      ),
    );
    await tester.tap(find.text('open'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await settle(tester);
    return db;
  }

  Future<void> openZip(WidgetTester tester) async {
    await tester.tap(find.text('Playlist and its songs'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await settle(tester);
  }

  for (final variant in themeVariants) {
    testWidgets('the choice and the zip sheet (${variant.name})', (tester) async {
      usePhoneWindow(tester);
      final db = await openChoice(
        tester,
        brightness: variant.brightness,
        textScale: variant.textScale,
      );
      expect(find.text('Export “Long drive”'), findsOneWidget);
      expect(find.text('4 songs. What do you want to save?'), findsOneWidget);
      expect(
        find.text('One .zip with the playlist file and the 4 song files · 227 MB'),
        findsOneWidget,
      );
      await expectAccessibleTapTargets(tester);
      await openZip(tester);
      expect(find.text('Save “Long drive.zip”'), findsOneWidget);
      expect(find.text('5 files · 227 MB'), findsOneWidget);
      expect(find.text('…and 1 more song file'), findsOneWidget);
      expect(find.text('Download'), findsOneWidget);
      await expectAccessibleTapTargets(tester);
      expect(tester.takeException(), isNull);
      await closeDatabase(tester, db);
    });
  }

  testWidgets('a sound mix says it saves the songs it holds now', (tester) async {
    usePhoneWindow(tester);
    final db = await openChoice(tester, isMix: true);
    expect(find.text('Export “Calm mix”'), findsOneWidget);
    expect(find.text('Saves the 2 songs it holds now.'), findsOneWidget);
    await closeDatabase(tester, db);
  });

  testWidgets('Save shows the progress, holds the sheet open, and says where the zip is', (
    tester,
  ) async {
    usePhoneWindow(tester);
    zips.finishesAtOnce = false;
    final db = await openChoice(tester);
    await openZip(tester);
    await tester.tap(find.text('Save'));
    await settle(tester);
    zips.progress(113500000);
    await settle(tester);
    expect(find.text('Saving… 114 MB of 227 MB'), findsOneWidget);
    expect(tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).value, 0.5);
    await tester.binding.handlePopRoute();
    await settle(tester);
    await tester.fling(find.text('Save “Long drive.zip”'), const Offset(0, 500), 3000);
    await settle(tester);
    expect(find.text('Save “Long drive.zip”'), findsOneWidget);
    expect(zips.cancelCount, 0);

    zips.finish();
    await settle(tester);
    expect(find.text('Save “Long drive.zip”'), findsNothing);
    expect(find.text('Saved “Long drive.zip” to Download'), findsOneWidget);
    expect(zips.saves.single.treeUri, isNull);
    expect(zips.saves.single.songs, hasLength(4));
    await closeDatabase(tester, db);
  });

  testWidgets('Cancel stops the saving and says nothing was saved', (tester) async {
    usePhoneWindow(tester);
    zips.finishesAtOnce = false;
    final db = await openChoice(tester);
    await openZip(tester);
    await tester.tap(find.text('Save'));
    await settle(tester);
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(zips.cancelCount, 1);
    expect(find.text('Export stopped. Nothing was saved.'), findsOneWidget);
    expect(find.text('Save “Long drive.zip”'), findsNothing);
    await closeDatabase(tester, db);
  });

  testWidgets('a failure is said on the sheet, and Save can be tried again', (tester) async {
    usePhoneWindow(tester);
    zips.finishesAtOnce = false;
    final db = await openChoice(tester);
    await openZip(tester);
    final cases = {
      const SongZipException(SongZipFailure.noSpace):
          'Not enough space for 227 MB. Nothing was saved.',
      const SongZipException(SongZipFailure.tooLarge):
          'This storage can’t hold a file of 227 MB. Nothing was saved.',
      const SongZipException(SongZipFailure.songUnreadable, songFileName: 'b.mp3'):
          'Couldn’t read “b.mp3”. Nothing was saved.',
      const SongZipException(SongZipFailure.folderUnavailable):
          'Couldn’t save in this folder. Nothing was saved.',
      const SongZipException(SongZipFailure.writeFailed):
          'Couldn’t save the .zip. Nothing was saved.',
    };
    for (final MapEntry(key: error, value: words) in cases.entries) {
      await tester.tap(find.text('Save'));
      await settle(tester);
      zips.fail(error);
      await settle(tester);
      expect(find.text(words), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
    }
    await closeDatabase(tester, db);
  });

  testWidgets('song files that can’t be read are left out, and it says so', (tester) async {
    usePhoneWindow(tester);
    zips.sizes = {1: 1000, 3: 1300000000};
    final db = await openChoice(tester);
    expect(
      find.text('One .zip with the playlist file and the 2 song files · 1.3 GB'),
      findsOneWidget,
    );
    await openZip(tester);
    expect(find.text('2 song files can’t be read, so they are left out.'), findsOneWidget);
    await closeDatabase(tester, db);
  });

  testWidgets('Android 9 and older ask for the folder first', (tester) async {
    usePhoneWindow(tester);
    zips.hasDownload = false;
    final db = await openChoice(tester);
    await openZip(tester);
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(zips.saves, isEmpty, reason: 'the folder picker was closed');

    exporter.pickedFolder = const ExportFolder(label: 'Zips', platformUri: 'content://test/tree/z');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(zips.saves.single.treeUri, 'content://test/tree/z');
    expect(find.text('Saved “Long drive.zip” to Zips'), findsOneWidget);
    await closeDatabase(tester, db);
  });
}
