import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/clock.dart';
import 'package:music_player/data/repositories/playlist_repository.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/features/export/export_choice_sheet.dart';
import 'package:music_player/features/export/export_sources.dart';
import 'package:music_player/features/export/playlist_file_exporter.dart';
import 'package:music_player/features/export/zip_export_sheet.dart';
import 'package:music_player/features/tag_editor/tag_editor_page.dart';
import 'package:music_player/features/tag_editor/tag_editor_view_model.dart';
import 'package:music_player/platform/fake_song_zip_service.dart';
import 'package:music_player/platform/fake_tag_editor_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import '../playlists/playlist_test_kit.dart';

/// A zip ends while the user types in a page above it (notification › Now playing › Edit tags).
void main() {
  setUpAll(loadAppFonts);
  testWidgets('typed tags above a zip export survive its end', (tester) async {
    usePhoneWindow(tester);
    final zips = FakeSongZipService(sizes: {1: 100000000, 2: 110000000})..finishesAtOnce = false;
    final files = FakeTagEditorService()
      ..addFile(1, {
        'TITLE': ['Tune'],
      });
    final (db, songIds) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
    final id = await tester.runAsync(() async {
      final repo = PlaylistRepository(db, systemClock);
      final id = await repo.create('Long drive');
      await repo.addSongs(id, songIds.take(2).toList());
      return id;
    });
    await tester.pumpWidget(
      pageApp(
        db,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showExportSheet(context, ExportOnePlaylist(id!)),
            child: const Text('open'),
          ),
        ),
        overrides: [
          playlistFileExporterProvider.overrideWithValue(FakePlaylistFileExporter()),
          songZipServiceProvider.overrideWithValue(zips),
          tagEditorServiceProvider.overrideWithValue(files),
        ],
      ),
    );
    Future<void> real() async {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await settle(tester);
    }

    await tester.tap(find.text('open'));
    await real();
    await tester.tap(find.text('Playlist and its songs'));
    await real();
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.byType(ZipExportSheet), findsOneWidget);

    unawaited(
      Navigator.of(tester.element(find.byType(ZipExportSheet)), rootNavigator: true).push(
        MaterialPageRoute<void>(
          builder: (_) => TagEditorPage(request: TagEditorRequest([songIds.first])),
        ),
      ),
    );
    await settle(tester);
    await real();
    await tester.enterText(find.byType(TextField).first, 'Half a new title');
    await settle(tester);
    expect(find.text('Half a new title'), findsWidgets);

    zips.finish();
    await settle(tester);
    await settle(tester);
    final isOpen = find.byType(TagEditorPage).evaluate().isNotEmpty;
    final isSheetGone = find.byType(ZipExportSheet, skipOffstage: false).evaluate().isEmpty;
    await closeDatabase(tester, db);
    expect(isOpen, isTrue, reason: 'the typed title is still there');
    expect(isSheetGone, isTrue);
  });
}
