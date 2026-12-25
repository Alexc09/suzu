import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/clock.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/playlist_repository.dart';
import 'package:music_player/data/smart_playlist_providers.dart';
import 'package:music_player/features/export/export_choice_sheet.dart';
import 'package:music_player/features/export/export_parts.dart';
import 'package:music_player/features/export/export_sources.dart';
import 'package:music_player/features/export/m3u8_builder.dart';
import 'package:music_player/features/export/playlist_file_exporter.dart';
import 'package:music_player/platform/fake_song_zip_service.dart';
import 'package:music_player/platform/file_export_exception.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/platform/song_zip_service.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';
import 'tools_layout_kit.dart';

/// The Export sheets hold their words in every language, at normal and at large text.
void main() {
  setUpAll(loadAppFonts);

  const songCount = 5;
  const folder = ExportFolder(label: 'Zips', platformUri: 'content://test/tree/z');
  late FakeSongZipService zips;
  late FakePlaylistFileExporter exporter;
  setUp(() {
    zips = FakeSongZipService(
      sizes: {for (var id = 1; id <= songCount; id++) id: 113500000},
      finishesAtOnce: false,
    );
    exporter = FakePlaylistFileExporter();
  });

  /// Opens Export for what [select] makes of a playlist and its made-up songs.
  Future<ToolsStage> openExport(
    WidgetTester tester,
    ExportSelection Function(int playlistId, List<int> songIds) select, {
    int songsWithoutProgressions = 0,
  }) async {
    final db = inMemoryDatabase();
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(db.close);
    });
    final (playlistId, songIds) = (await tester.runAsync(() async {
      final ids = await seedSongs(db, [
        for (var id = 1; id <= songCount; id++)
          scannedSong(id, title: 'Made-up Lanterns $id', artist: 'Made-up Band'),
      ]);
      final playlists = PlaylistRepository(db, systemClock);
      final playlistId = await playlists.create('Made-up drive');
      await playlists.addSongs(playlistId, ids);
      return (playlistId, ids);
    }))!;
    final stage = ToolsStage(tester);
    await stage.show([
      databaseProvider.overrideWithValue(db),
      playlistFileExporterProvider.overrideWithValue(exporter),
      songZipServiceProvider.overrideWithValue(zips),
      smartPlaylistSongsProvider.overrideWith(
        (ref) async => [
          SmartPlaylistSongs(
            playlist: SmartPlaylist(
              id: 4,
              name: 'Made-up evenings',
              rules: const [],
              createdAt: DateTime(2026),
              updatedAt: DateTime(2026),
            ),
            songIds: songIds,
            soFar: songsWithoutProgressions > 0 ? SmartSoFar.progressionsFailed : null,
            waitingSongCount: songsWithoutProgressions,
          ),
        ],
      ),
    ], (context) => showExportSheet(context, select(playlistId, songIds)));
    return stage;
  }

  ExportSelection onePlaylist(int playlistId, List<int> songIds) => ExportOnePlaylist(playlistId);

  testWidgets('the choice', (tester) async {
    final stage = await openExport(
      tester,
      (_, songIds) => ExportSoundMix(title: 'Made-up mix', songIds: songIds),
    );
    await stage.check('Export choice');
    stage.expectNoFaults();
  });

  testWidgets('nothing to export', (tester) async {
    final stage = await openExport(
      tester,
      (_, _) => const ExportSoundMix(title: 'Made-up mix', songIds: []),
    );
    await stage.check('Export nothing');
    stage.expectNoFaults();
  });

  testWidgets('chord progressions are missing', (tester) async {
    final stage = await openExport(
      tester,
      (_, _) => const ExportSmartPlaylist(4),
      songsWithoutProgressions: 3,
    );
    await stage.check('Export lacks progressions');
    stage.expectNoFaults();
  });

  testWidgets('the playlist file, and a save that fails', (tester) async {
    final stage = await openExport(tester, onePlaylist);
    await stage.tap(find.text('Playlist file only'));
    await stage.check('Playlist file');
    // The check cannot see a broken word in a path, because of its invisible break marks.
    final folderName = find.text(ExportFolderRow.pathWords('Music/Playlists'));
    final oneLine = tester.getSize(folderName).height;
    await stage.lookAt('en', 2);
    expect(tester.getSize(folderName).height, closeTo(oneLine * 2, 1));
    await stage.lookAt('en', 1);
    exporter
      ..pickedFolder = folder
      ..failure = const FileExportException(FileExportFailure.writeFailed, 'disk full');
    await stage.tap(find.text('Save'));
    expect(find.text("Couldn't save the file. Try again."), findsOneWidget);
    stage.expectNoFaults();
  });

  testWidgets('the file of a smart playlist', (tester) async {
    final stage = await openExport(tester, (_, _) => const ExportSmartPlaylist(4));
    await stage.tap(find.text('Playlist file only'));
    await stage.check('Smart playlist file');
    stage.expectNoFaults();
  });

  testWidgets('all playlists', (tester) async {
    final stage = await openExport(tester, (_, _) => const ExportAllPlaylists());
    await stage.check('All playlists');
    stage.expectNoFaults();
  });

  testWidgets('the zip: before, while saving and after each failure', (tester) async {
    zips.sizes.remove(songCount);
    final stage = await openExport(tester, onePlaylist);
    await stage.tap(find.text('Playlist and its songs'));
    await stage.check('Zip, a song left out');
    await stage.tap(find.text('Save'));
    zips.progress(113500000);
    await stage.check('Zip saving');
    for (final (index, failure) in [
      SongZipFailure.noSpace,
      SongZipFailure.tooLarge,
      SongZipFailure.songUnreadable,
      SongZipFailure.folderUnavailable,
      SongZipFailure.writeFailed,
    ].indexed) {
      if (index > 0) await stage.tap(find.text('Save'));
      zips.fail(SongZipException(failure, songFileName: 'Made-up Lanterns 2.mp3'));
      await stage.settle();
      await stage.check('Zip ${failure.name}');
    }
    stage.expectNoFaults();
  });
}
