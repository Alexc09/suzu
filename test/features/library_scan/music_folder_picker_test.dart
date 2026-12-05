import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/library_scan/library_scan_state.dart';
import 'package:music_player/features/library_scan/library_scan_view_model.dart';
import 'package:music_player/features/library_scan/music_folder_picker_state.dart';
import 'package:music_player/features/library_scan/music_folder_picker_view_model.dart';
import 'package:music_player/features/library_scan/not_music_folder_hints.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../data/test_kit.dart';
import 'scan_test_kit.dart';

void main() {
  late AppDatabase db;
  late FakeLibraryService library;
  late ProviderContainer container;

  setUp(() {
    db = inMemoryDatabase();
    library = FakeLibraryService(
      songs: [
        songRecord(1),
        songRecord(2),
        songRecord(3, folder: 'Music/Ringtones/'),
      ],
      isPermissionGranted: true,
    );
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        libraryServiceProvider.overrideWithValue(library),
        notMusicFolderHintsProvider.overrideWith(
          (ref) =>
              NotMusicFolderHints([RegExp('ringtones?', caseSensitive: false)]),
        ),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<MusicFolderPickerLoaded> loaded() async {
    container.listen(musicFolderPickerProvider, (_, _) {});
    await pumpEventQueue();
    return container.read(musicFolderPickerProvider) as MusicFolderPickerLoaded;
  }

  test(
    'on first start every folder is ticked except ones that look like ringtones',
    () async {
      final state = await loaded();
      expect(state.folders, hasLength(2));
      expect(state.tickedPaths, {musicRoot});
      expect(state.notMusicKinds, {'$musicRoot/Ringtones': 'ringtones'});
      expect(state.tickedSongCount, 2);
      expect(state.hasUnsavedChanges, isTrue);
    },
  );

  test(
    'an unticked folder counts its songs as skipped; saving leaves it out and scans',
    () async {
      await loaded();
      final picker = container.read(musicFolderPickerProvider.notifier);

      final state =
          container.read(musicFolderPickerProvider) as MusicFolderPickerLoaded;
      expect(state.skippedFolderCount, 1);
      expect(state.skippedSongCount, 1);

      await picker.saveAndScan();
      await pumpEventQueue();
      expect(
        (container.read(musicFolderPickerProvider) as MusicFolderPickerLoaded)
            .hasUnsavedChanges,
        isFalse,
      );
      expect((await db.select(db.musicFolders).get()).map((f) => f.path), [
        musicRoot,
      ]);
      expect(library.scannedFolderPaths, [
        [musicRoot],
      ]);
      // Let the scan started in the background settle before the database closes.
      while (container.read(libraryScanProvider) is LibraryScanRunning) {
        await pumpEventQueue();
      }
    },
  );

  test('saved folders come back ticked; tick all ticks the rest', () async {
    await db
        .into(db.musicFolders)
        .insert(
          MusicFoldersCompanion.insert(
            path: musicRoot,
            relativePath: 'Music/',
            addedAt: DateTime(2026),
          ),
        );
    final state = await loaded();
    expect(state.tickedPaths, {musicRoot});
    expect(state.hasUnsavedChanges, isFalse);
    expect(state.notMusicKinds, isEmpty);

    container.read(musicFolderPickerProvider.notifier).tickAll();
    expect(
      (container.read(musicFolderPickerProvider) as MusicFolderPickerLoaded)
          .tickedPaths,
      hasLength(2),
    );
  });

  test('without music access the picker says so', () async {
    library.isPermissionGranted = false;
    container.listen(musicFolderPickerProvider, (_, _) {});
    await pumpEventQueue();
    expect(
      container.read(musicFolderPickerProvider),
      isA<MusicFolderPickerAccessLost>(),
    );
  });

  test('a folder that looks like ringtones can be ticked again', () async {
    await loaded();
    container
        .read(musicFolderPickerProvider.notifier)
        .toggle('$musicRoot/Ringtones');
    final state =
        container.read(musicFolderPickerProvider) as MusicFolderPickerLoaded;
    expect(state.tickedPaths, {musicRoot, '$musicRoot/Ringtones'});
    expect(state.skippedFolderCount, 0);
  });
}
