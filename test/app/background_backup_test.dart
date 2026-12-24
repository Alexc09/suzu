import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/background_backup.dart';
import 'package:music_player/app/wiring/auto_backup.dart';
import 'package:music_player/core/clock.dart' as core;
import 'package:music_player/data/backup/backup_providers.dart';
import 'package:music_player/data/backup/backup_zip.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/backup_settings_store.dart';
import 'package:music_player/data/settings/key_value_settings.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/settings/backup/backup_view_model.dart';
import 'package:music_player/features/settings/settings_ports.dart';
import 'package:music_player/platform/bridge/bridge.g.dart' show BackgroundBackupOutcome;
import 'package:music_player/platform/fake_backup_folder_service.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/providers.dart';

import '../data/backup/backup_test_kit.dart'
    show fileInTestFolder, fullResult, seedPlaylist, temporaryFolderOfTest;
import '../data/test_kit.dart';

const _folderUri = 'content://tree/primary%3AMusic%2FBackups';

/// One made-up phone: in-memory database and settings file, a fake folder, 6 Dec 2026 09:30.
class _Phone {
  _Phone({bool isAutomatic = true})
    : store = InMemorySettingsStore({
        BackupSettingsStore.folderUriKey: _folderUri,
        BackupSettingsStore.folderLabelKey: 'Backups',
        BackupSettingsStore.isAutomaticKey: isAutomatic,
      });

  final AppDatabase db = inMemoryDatabase();
  final Directory temporaryFolder = temporaryFolderOfTest();
  final InMemorySettingsStore store;
  final FakeBackupFolderService folder = FakeBackupFolderService();
  final core.FixedClock clock = core.FixedClock(DateTime(2026, 12, 6, 9, 30));
  final List<bool> schedules = [];

  List<Override> get overrides => [
    databaseProvider.overrideWithValue(db),
    sharedSettingsStoreProvider.overrideWithValue(store),
    backupFolderServiceProvider.overrideWithValue(folder),
    soundServiceProvider.overrideWithValue(FakeSoundService()),
    core.clockProvider.overrideWithValue(clock),
    backupBackgroundRunnerProvider.overrideWithValue(<R>(work) async => await work()),
    backupTemporaryFolderProvider.overrideWithValue(() async => temporaryFolder),
    automaticBackupScheduleProvider.overrideWithValue(({required bool isOn}) async {
      schedules.add(isOn);
    }),
  ];

  ProviderContainer container() {
    final container = ProviderContainer(overrides: overrides);
    addTearDown(container.dispose);
    return container;
  }

  Future<BackupSettings> savedSettings() => BackupSettingsStore(KeyValueSettings(store)).read();

  /// Something of the user's, so a backup has a reason to be made.
  Future<void> addPlaylist([String name = 'Road trip']) => seedPlaylist(db, name, []);

  List<String> get fileNames => [...?folder.filesByFolder[_folderUri]?.keys];
}

void main() {
  late _Phone phone;

  setUp(() async {
    phone = _Phone();
    await phone.addPlaylist();
  });
  tearDown(() => phone.db.close());

  test('makes the same backup file as the app, and records the time Settings shows', () async {
    final inApp = _Phone();
    addTearDown(inApp.db.close);
    await inApp.addPlaylist();
    await inApp.container().read(backupViewModelProvider.notifier).backUpIfDue();

    final outcome = await runBackgroundBackup(phone.container());

    expect(outcome, BackgroundBackupOutcome.saved);
    final files = phone.folder.filesByFolder[_folderUri]!;
    expect(files.keys, ['backup-2026-12-06-0930.zip']);
    expect(files.keys, inApp.folder.filesByFolder[_folderUri]!.keys);
    expect(files.values.single.bytes, inApp.folder.filesByFolder[_folderUri]!.values.single.bytes);
    expect((await phone.savedSettings()).lastBackupAt, DateTime(2026, 12, 6, 9, 30));
  });

  test('the file holds the AI results too', () async {
    final id = (await seedSongs(phone.db, [scannedSong(1)])).single;
    await phone.db.into(phone.db.songAnalysis).insert(fullResult(id));
    await runBackgroundBackup(phone.container());
    final file = phone.folder.filesByFolder[_folderUri]!.values.single.bytes;
    final document = decodeBackupFile(
      fileInTestFolder(file),
      maxJsonBytes: 1 << 20,
      maxAnalysisBytes: 1 << 20,
      maxChordsBytes: 1 << 20,
    );
    expect(document.analysis!.songs.single.result.embedding, fullResult(id).embedding);
  });

  test('does nothing when no backup is due: the same day, or automatic backup off', () async {
    expect(await runBackgroundBackup(phone.container()), BackgroundBackupOutcome.saved);
    phone.clock.time = DateTime(2026, 12, 6, 23);
    expect(await runBackgroundBackup(phone.container()), BackgroundBackupOutcome.notDue);
    expect(phone.folder.filesByFolder[_folderUri], hasLength(1));

    final off = _Phone(isAutomatic: false);
    addTearDown(off.db.close);
    expect(await runBackgroundBackup(off.container()), BackgroundBackupOutcome.notDue);
    expect(off.folder.filesByFolder[_folderUri], isNull);
  });

  test(
    'an app that holds nothing of the user\'s writes no file, and is done for the day',
    () async {
      final empty = _Phone();
      addTearDown(empty.db.close);

      expect(await runBackgroundBackup(empty.container()), BackgroundBackupOutcome.notDue);
      expect(empty.fileNames, isEmpty);
      final settings = await empty.savedSettings();
      expect(settings.lastCheckedAt, DateTime(2026, 12, 6, 9, 30));
      expect(settings.lastBackupAt, isNull);
      expect(settings.lastFailedAt, isNull);

      // Not tried again the same day; the next day, with a playlist, it is made.
      empty.clock.time = DateTime(2026, 12, 6, 23);
      await empty.addPlaylist();
      expect(await runBackgroundBackup(empty.container()), BackgroundBackupOutcome.notDue);
      expect(empty.fileNames, isEmpty);
      empty.clock.time = DateTime(2026, 12, 7, 9);
      expect(await runBackgroundBackup(empty.container()), BackgroundBackupOutcome.saved);
      expect(empty.fileNames, ['backup-2026-12-07-0900.zip']);
    },
  );

  test(
    'nothing changed since the last backup: no new file, no failure, done for the day',
    () async {
      expect(await runBackgroundBackup(phone.container()), BackgroundBackupOutcome.saved);
      phone.clock.time = DateTime(2026, 12, 7, 9);

      expect(await runBackgroundBackup(phone.container()), BackgroundBackupOutcome.notDue);
      expect(phone.fileNames, ['backup-2026-12-06-0930.zip']);
      final settings = await phone.savedSettings();
      expect(settings.lastBackupAt, DateTime(2026, 12, 6, 9, 30), reason: 'when the file was made');
      expect(settings.lastCheckedAt, DateTime(2026, 12, 7, 9));
      expect(settings.lastFailedAt, isNull);

      // A change the next day is saved.
      phone.clock.time = DateTime(2026, 12, 8, 9);
      await phone.addPlaylist('Gym');
      expect(await runBackgroundBackup(phone.container()), BackgroundBackupOutcome.saved);
      expect(phone.fileNames, ['backup-2026-12-06-0930.zip', 'backup-2026-12-08-0900.zip']);
    },
  );

  test('the app’s start deletes the files of an ended backup, also when none is due', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final off = _Phone(isAutomatic: false);
    addTearDown(off.db.close);
    final ended = Directory('${off.temporaryFolder.path}/library-backup-${pid + 1}-abc')
      ..createSync();

    off.container().read(autoBackupRunnerProvider);
    await pumpEventQueue();

    expect(ended.existsSync(), isFalse);
    expect(off.fileNames, isEmpty);
  });

  test('a folder that is gone is reported and shows as a failed backup', () async {
    phone.folder.unavailableFolders.add(_folderUri);
    expect(await runBackgroundBackup(phone.container()), BackgroundBackupOutcome.failed);
    expect((await phone.savedSettings()).lastFailedAt, DateTime(2026, 12, 6, 9, 30));
  });

  test('each Settings › Backup change tells the job whether to run', () async {
    final noFolder = _Phone(isAutomatic: false);
    addTearDown(noFolder.db.close);
    noFolder.store.saved.remove(BackupSettingsStore.folderUriKey);
    final viewModel = noFolder.container().read(backupViewModelProvider.notifier);
    await viewModel.refresh();

    await viewModel.setAutomatic(true);
    await viewModel.setInterval(BackupInterval.weekly);
    expect(noFolder.schedules, [false, false], reason: 'on, but no folder to write to');

    final withFolder = phone.container().read(backupViewModelProvider.notifier);
    await withFolder.refresh();
    await withFolder.setInterval(BackupInterval.weekly);
    await withFolder.setAutomatic(false);
    await withFolder.setAutomatic(true);
    expect(phone.schedules, [true, false, true]);
  });
}
