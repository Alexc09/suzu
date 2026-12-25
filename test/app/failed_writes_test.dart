import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/clock.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/playlist_repository.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/library_scan/music_folder_picker_step.dart';
import 'package:music_player/features/library_scan/not_music_folder_hints.dart';
import 'package:music_player/features/playlists/add_to_playlist_sheet.dart';
import 'package:music_player/features/playlists/playlists_page.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';

import '../core/ui_test_kit.dart';
import '../data/test_kit.dart';
import '../features/library_scan/scan_test_kit.dart';
import '../features/playlists/playlist_test_kit.dart';

/// Refuses writes while [isFull], as `settings.json` on a full phone.
class _FullStore extends InMemorySettingsStore {
  bool isFull = false;

  @override
  Future<void> write(Map<String, Object?> settings) async {
    if (isFull) throw const FileSystemException('writeFrom failed', 'settings.json');
    await super.write(settings);
  }
}

/// A full phone: what the user did must not disappear without a word.
void main() {
  setUpAll(loadAppFonts);

  Future<void> refuse(AppDatabase db, String table) => db.customStatement(
    'CREATE TRIGGER full BEFORE INSERT ON $table '
    "BEGIN SELECT RAISE(ABORT, 'database or disk is full'); END",
  );

  Future<void> waitForWrite(WidgetTester tester) async {
    for (var i = 0; i < 2; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
      await settle(tester);
    }
  }

  testWidgets('Add to playlist with a new one: says so, and the songs stay ticked', (tester) async {
    usePhoneWindow(tester);
    final (db, ids) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
    final answers = <bool>[];
    await tester.pumpWidget(
      pageApp(
        db,
        Builder(
          builder: (context) => TextButton(
            onPressed: () async => answers.add(
              await showAddSongsToPlaylistSheet(
                context,
                songIds: ids.take(3).toList(),
                songTitles: [for (var i = 0; i < 3; i++) madeUpSongs[i].title],
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    Future<void> addToNew(String name) async {
      await tester.tap(find.text('open'));
      await settle(tester);
      await settle(tester);
      await tester.tap(find.text('New playlist'));
      await settle(tester);
      await tester.enterText(find.byType(TextField), name);
      await tester.pump();
      await tester.tap(find.text('Create'));
      await waitForWrite(tester);
    }

    await tester.runAsync(() => refuse(db, 'playlist_songs'));
    await addToNew('Road trip');
    expect(tester.takeException(), isNull);
    expect(find.text('Couldn’t save. Nothing was changed.'), findsOneWidget);
    expect(answers, [false], reason: 'true ends the ticking');

    await tester.runAsync(() => db.customStatement('DROP TRIGGER full'));
    await addToNew('Road trip');
    expect(answers, [false, true]);
    await closeDatabase(tester, db);
  });

  testWidgets('Undo of a deleted playlist: says so, and Try again brings it back', (tester) async {
    usePhoneWindow(tester);
    final (db, ids) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
    final repository = PlaylistRepository(db, systemClock);
    await tester.runAsync(() => repository.createWithSongs('Road trip', ids));
    await tester.pumpWidget(pageApp(db, const PlaylistsPage()));
    await settle(tester);
    await tester.longPress(find.text('Road trip'));
    await settle(tester);
    await tester.tap(find.text('Delete'));
    await waitForWrite(tester);
    await tester.runAsync(() => refuse(db, 'playlists'));
    await tester.tap(find.text('Undo'));
    await waitForWrite(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Couldn’t undo.'), findsOneWidget);

    await tester.runAsync(() => db.customStatement('DROP TRIGGER full'));
    await tester.tap(find.text('Try again'));
    await waitForWrite(tester);
    expect(find.text('Couldn’t undo.'), findsNothing);
    expect(await tester.runAsync(repository.allNames), ['Road trip']);
    await closeDatabase(tester, db);
  });

  testWidgets('first setup, Continue: says why it does not go on', (tester) async {
    usePhoneWindow(tester);
    final db = inMemoryDatabase();
    final settings = _FullStore();
    var savedCount = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          sharedSettingsStoreProvider.overrideWithValue(settings),
          libraryServiceProvider.overrideWithValue(
            FakeLibraryService(songs: [songRecord(1)], isPermissionGranted: true),
          ),
          notMusicFolderHintsProvider.overrideWithValue(const AsyncData(NotMusicFolderHints([]))),
        ],
        child: themedApp(
          MusicFolderPickerStep(
            header: const Text('Pick music folders'),
            continueLabel: 'Continue',
            onSaved: () => savedCount++,
          ),
          disableAnimations: true,
        ),
      ),
    );
    await waitForWrite(tester);
    settings.isFull = true;
    await tester.tap(find.text('Continue'));
    await waitForWrite(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Couldn’t save. Nothing was changed.'), findsOneWidget);
    expect(savedCount, 0);

    settings.isFull = false;
    ScaffoldMessenger.of(tester.element(find.text('Continue'))).removeCurrentSnackBar();
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await waitForWrite(tester);
    expect(savedCount, 1);
    await closeDatabase(tester, db);
  });
}
