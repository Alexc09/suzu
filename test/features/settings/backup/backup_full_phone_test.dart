import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/clock.dart' as core;
import 'package:music_player/data/backup/backup_providers.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/backup_settings_store.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/features/settings/backup/backup_page.dart';
import 'package:music_player/features/settings/backup/backup_view_model.dart';
import 'package:music_player/platform/fake_backup_folder_service.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/fake_system_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';

import '../../../core/ui_test_kit.dart';
import '../../../data/backup/backup_test_kit.dart' show seedPlaylist, temporaryFolderOfTest;
import '../../../data/settings/full_settings_store.dart';
import '../../../data/test_kit.dart';
import '../../analysis_fakes.dart';

const _uri = 'content://tree/primary%3AMusic%2FBackups';

void main() {
  setUpAll(loadAppFonts);
  late AppDatabase db;
  late FullSettingsStore store;
  late FakeBackupFolderService folder;
  late Directory temporary;
  late bool isTempFull;

  List<Override> overrides() => [
    databaseProvider.overrideWithValue(db),
    sharedSettingsStoreProvider.overrideWithValue(store),
    backupFolderServiceProvider.overrideWithValue(folder),
    soundServiceProvider.overrideWithValue(FakeSoundService()),
    libraryServiceProvider.overrideWithValue(FakeLibraryService()),
    systemServiceProvider.overrideWithValue(
      FakeSystemService(
        folderToPick: const ExportFolder(
          treeUri: _uri,
          storageRoot: 'primary',
          relativePath: 'Music/Backups',
          label: 'Backups',
        ),
      ),
    ),
    core.clockProvider.overrideWithValue(core.FixedClock(DateTime(2026, 12, 6, 9, 30))),
    ...FakeAnalysis(notRunningProgress(2, 10)).overrides,
    backupBackgroundRunnerProvider.overrideWithValue(<R>(work) async => await work()),
    backupTemporaryFolderProvider.overrideWithValue(
      () async => isTempFull ? throw const FileSystemException('full', 'cache') : temporary,
    ),
  ];

  setUp(() {
    db = inMemoryDatabase();
    store = FullSettingsStore();
    folder = FakeBackupFolderService();
    temporary = temporaryFolderOfTest();
    isTempFull = false;
  });
  tearDown(() => db.close());

  Future<void> wait(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  test('on a full phone the backup says that it failed, and works again with space', () async {
    store.saved = {
      BackupSettingsStore.folderUriKey: _uri,
      BackupSettingsStore.folderLabelKey: 'Backups',
    };
    final ids = await seedSongs(db, [scannedSong(1, title: 'First song')]);
    await seedPlaylist(db, 'Evening', ids);
    final container = ProviderContainer(overrides: overrides());
    addTearDown(container.dispose);
    store.isFull = isTempFull = true;
    final result = await container.read(backupViewModelProvider.notifier).backUpNow();
    store.isFull = isTempFull = false;
    final again = await container.read(backupViewModelProvider.notifier).backUpNow();
    expect(again, isA<BackupSaved>(), reason: 'works again');
    expect(result, isA<BackupNotSaved>());
  });

  test('two calls before the settings are read make one backup', () async {
    store.saved = {
      BackupSettingsStore.folderUriKey: _uri,
      BackupSettingsStore.folderLabelKey: 'Backups',
    };
    final ids = await seedSongs(db, [scannedSong(1, title: 'First song')]);
    await seedPlaylist(db, 'Evening', ids);
    final container = ProviderContainer(overrides: overrides());
    addTearDown(container.dispose);
    final backups = container.read(backupViewModelProvider.notifier);
    final results = await Future.wait([backups.backUpNow(), backups.backUpNow()]);
    expect(results.whereType<BackupSaved>(), hasLength(1));
    expect(results.whereType<BackupAlreadyRunning>(), hasLength(1));
  });

  testWidgets('the page tells it too', (tester) async {
    usePhoneWindow(tester);
    store.saved = {
      BackupSettingsStore.folderUriKey: _uri,
      BackupSettingsStore.folderLabelKey: 'Backups',
    };
    await tester.runAsync(() async {
      final ids = await seedSongs(db, [scannedSong(1, title: 'First song')]);
      await seedPlaylist(db, 'Evening', ids);
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides(),
        child: themedApp(const BackupPage(), disableAnimations: true),
      ),
    );
    await wait(tester);
    store.isFull = isTempFull = true;
    await tester.tap(find.text('Back up now').first);
    await wait(tester);
    final error = tester.takeException();
    expect(find.byType(SnackBar), findsOneWidget);
    store.isFull = isTempFull = false;
    await tester.pumpWidget(const SizedBox());
    await wait(tester);
    expect(error, isNull);
  });
}
