import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/clock.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/repositories/playlist_repository.dart';
import 'package:music_player/data/smart_playlist_providers.dart';
import 'package:music_player/features/export/export_choice_sheet.dart';
import 'package:music_player/features/export/export_parts.dart';
import 'package:music_player/features/export/export_sheet.dart';
import 'package:music_player/features/export/export_sources.dart';
import 'package:music_player/features/export/m3u8_builder.dart';
import 'package:music_player/features/export/playlist_file_exporter.dart';
import 'package:music_player/platform/fake_song_zip_service.dart';
import 'package:music_player/platform/file_export_exception.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import '../playlists/playlist_test_kit.dart';

/// A folder on a slow card: each save takes [saveTime].
class _SlowExporter extends FakePlaylistFileExporter {
  _SlowExporter({super.pickedFolder});

  static const saveTime = Duration(milliseconds: 400);

  @override
  Future<void> saveFiles(ExportFolder folder, List<PlaylistFile> files) async {
    await Future<void>.delayed(saveTime);
    return super.saveFiles(folder, files);
  }
}

void main() {
  setUpAll(loadAppFonts);

  Future<(AppDatabase, int)> seedPlaylist(WidgetTester tester) async {
    final (db, songIds) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
    final id = await tester.runAsync(() async {
      final repo = PlaylistRepository(db, systemClock);
      final id = await repo.create('Road trip');
      await repo.addSongs(id, [songIds[0], songIds[1], songIds[3]]);
      return id;
    });
    return (db, id!);
  }

  Widget opener(int playlistId) => Builder(
    builder: (context) => TextButton(
      onPressed: () => showExportSheet(context, ExportOnePlaylist(playlistId)),
      child: const Text('open'),
    ),
  );

  Future<void> open(WidgetTester tester) async {
    await tester.tap(find.text('open'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await settle(tester);
    await tester.tap(find.text('Playlist file only'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await settle(tester);
  }

  for (final variant in themeVariants) {
    testWidgets('Export sheet shows targets, preview and folder (${variant.name})', (tester) async {
      usePhoneWindow(tester);
      final (db, id) = await seedPlaylist(tester);
      await tester.pumpWidget(
        pageApp(
          db,
          opener(id),
          overrides: [
            playlistFileExporterProvider.overrideWithValue(FakePlaylistFileExporter()),
            songZipServiceProvider.overrideWithValue(FakeSongZipService()),
          ],
          brightness: variant.brightness,
          textScale: variant.textScale,
        ),
      );
      await open(tester);
      expect(find.text('Export playlist'), findsOneWidget);
      expect(find.text('“Road trip” · 3 songs'), findsOneWidget);
      expect(find.text('Road trip.m3u8'), findsOneWidget);
      expect(find.text('…and 1 more song'), findsOneWidget);
      expect(find.text(ExportFolderRow.pathWords('Music/Playlists')), findsOneWidget);
      await expectAccessibleTapTargets(tester);
      expect(tester.takeException(), isNull);
      await closeDatabase(tester, db);
    });
  }

  testWidgets('a smart playlist says the file keeps the songs it holds now', (tester) async {
    usePhoneWindow(tester);
    final (db, songIds) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
    await tester.pumpWidget(
      pageApp(
        db,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showExportSheet(context, const ExportSmartPlaylist(4)),
            child: const Text('open'),
          ),
        ),
        overrides: [
          playlistFileExporterProvider.overrideWithValue(FakePlaylistFileExporter()),
          songZipServiceProvider.overrideWithValue(FakeSongZipService()),
          smartPlaylistSongsProvider.overrideWith(
            (ref) async => [
              SmartPlaylistSongs(
                playlist: SmartPlaylist(
                  id: 4,
                  name: 'Calm evenings',
                  rules: const [],
                  createdAt: DateTime(2026),
                  updatedAt: DateTime(2026),
                ),
                songIds: [songIds[0], songIds[1]],
              ),
            ],
          ),
        ],
      ),
    );
    await open(tester);
    expect(find.text('“Calm evenings” · 2 songs'), findsOneWidget);
    expect(
      find.text('Saves the 2 songs it holds now. The file will not change later.'),
      findsOneWidget,
    );
    expect(find.text('Calm evenings.m3u8'), findsOneWidget);
    expect(find.text('Save to'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await closeDatabase(tester, db);
  });

  testWidgets('Save asks for the folder, writes the file and says where; a failure says so', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final (db, id) = await seedPlaylist(tester);
    final exporter = FakePlaylistFileExporter(
      pickedFolder: const ExportFolder(
        label: 'Music/Playlists',
        storageRoot: primaryStorageRoot,
        relativePath: 'Music/Playlists',
        platformUri: 'content://test/tree/primary%3AMusic%2FPlaylists',
      ),
    );
    await tester.pumpWidget(
      pageApp(
        db,
        opener(id),
        overrides: [
          playlistFileExporterProvider.overrideWithValue(exporter),
          songZipServiceProvider.overrideWithValue(FakeSongZipService()),
        ],
      ),
    );
    await open(tester);
    await tester.tap(find.text('For a computer'));
    await settle(tester);
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(exporter.saved.single.files.single.text, contains('../Test/song 1.mp3'));
    expect(find.text('Exported “Road trip” (3 songs) to Music/Playlists'), findsOneWidget);

    exporter.failure = const FileExportException(FileExportFailure.writeFailed, 'disk full');
    await open(tester);
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await settle(tester);
    // The sheet is still open, so the message must not lie behind it.
    expect(find.text('Export playlist'), findsOneWidget);
    expect(find.text("Couldn't save the file. Try again.").hitTestable(), findsOneWidget);
    await closeDatabase(tester, db);
  });

  testWidgets('closing the sheet while Save works leaves the page below open', (tester) async {
    usePhoneWindow(tester);
    final (db, id) = await seedPlaylist(tester);
    final exporter = _SlowExporter(
      pickedFolder: const ExportFolder(
        label: 'Music/Playlists',
        storageRoot: primaryStorageRoot,
        relativePath: 'Music/Playlists',
        platformUri: 'content://test/tree/primary%3AMusic%2FPlaylists',
      ),
    );
    await tester.pumpWidget(
      pageApp(
        db,
        opener(id),
        overrides: [
          playlistFileExporterProvider.overrideWithValue(exporter),
          songZipServiceProvider.overrideWithValue(FakeSongZipService()),
        ],
      ),
    );
    await open(tester);
    final navigator = Navigator.of(tester.element(find.byType(ExportSheet)));
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    // The save ends while the sheet still slides away.
    await tester.pump(_SlowExporter.saveTime - const Duration(milliseconds: 100));
    await navigator.maybePop();
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await settle(tester);
    expect(exporter.saved, hasLength(1));
    expect(find.byType(ExportSheet), findsNothing);
    expect(find.text('open'), findsOneWidget);
    await closeDatabase(tester, db);
  });
}
