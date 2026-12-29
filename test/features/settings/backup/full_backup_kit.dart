import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/clock.dart' as core;
import 'package:music_player/data/backup/backup_providers.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/backup_settings_store.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/platform/fake_backup_folder_service.dart';
import 'package:music_player/platform/fake_full_backup_service.dart';
import 'package:music_player/platform/fake_song_restore_service.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/fake_system_service.dart';
import 'package:music_player/platform/full_backup_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';

import '../../../data/backup/backup_test_kit.dart' show temporaryFolderOfTest;
import '../../../data/full_phone.dart';
import '../../../data/settings/full_settings_store.dart';
import '../../../data/test_kit.dart';
import '../../analysis_fakes.dart';

const String fullBackupFolderUri = 'content://made.up/tree/primary%3AMusic%2FBackups';
const String fullBackupName = 'full-backup-2026-12-06-0930.zip';
const String smallBackupName = 'backup-2026-12-05-0300.zip';
const int gigabyte = 1024 * 1024 * 1024;

/// A phone with a backup folder, one usual backup in it and three made-up songs. The time is 6 Dec 2026, 09:30.
class FullBackupPhone {
  FullBackupPhone({bool isOn = false, bool hasFolder = true, FullBackupState? job})
    : jobs = FakeFullBackupService(state: job) {
    settings.saved = {
      if (hasFolder) BackupSettingsStore.folderUriKey: fullBackupFolderUri,
      if (hasFolder) BackupSettingsStore.folderLabelKey: 'Backups',
      if (isOn) BackupSettingsStore.includesSongsKey: true,
    };
    folder.addFile(fullBackupFolderUri, smallBackupName, Uint8List(1500000));
    addTearDown(storage.database.close);
  }

  final FullPhone storage = FullPhone();
  final FullSettingsStore settings = FullSettingsStore();
  final FakeBackupFolderService folder = FakeBackupFolderService();
  final FakeFullBackupService jobs;
  final Directory _temporary = temporaryFolderOfTest();
  late final FakeSongRestoreService restore = FakeSongRestoreService(
    cache: _temporary,
    kept: temporaryFolderOfTest(),
    backups: jobs,
  );

  /// No room for the usual backup file.
  bool isTemporaryFull = false;

  Future<void> addSongs() => seedSongs(storage.database, [
    scannedSong(1, title: 'First song', artist: 'The Made Ups'),
    scannedSong(2, title: 'Second song'),
    scannedSong(3, title: 'Third song'),
  ]);

  List<Override> get overrides => [
    databaseProvider.overrideWithValue(storage.database),
    sharedSettingsStoreProvider.overrideWithValue(settings),
    backupFolderServiceProvider.overrideWithValue(folder),
    fullBackupServiceProvider.overrideWithValue(jobs),
    songRestoreServiceProvider.overrideWithValue(restore),
    soundServiceProvider.overrideWithValue(FakeSoundService()),
    systemServiceProvider.overrideWithValue(
      FakeSystemService(
        folderToPick: const ExportFolder(
          treeUri: fullBackupFolderUri,
          storageRoot: 'primary',
          relativePath: 'Music/Backups',
          label: 'Backups',
        ),
      ),
    ),
    core.clockProvider.overrideWithValue(core.FixedClock(DateTime(2026, 12, 6, 9, 30))),
    ...FakeAnalysis().overrides,
    backupBackgroundRunnerProvider.overrideWithValue(<R>(work) async => await work()),
    backupTemporaryFolderProvider.overrideWithValue(
      () async => isTemporaryFull ? throw const FileSystemException('full', 'cache') : _temporary,
    ),
  ];

  ProviderContainer container() {
    final container = ProviderContainer(overrides: overrides);
    addTearDown(container.dispose);
    return container;
  }
}

FullBackupSaved saved(ExportFolder? folder, {int leftOut = 0}) => FullBackupSaved(
  folder: backupsFolder,
  fileName: fullBackupName,
  songCount: 3,
  sizeBytes: 4 * gigabyte,
  leftOut: [
    for (var i = 1; i <= leftOut; i++)
      FullBackupLeftOut(path: 'Music/lost$i.mp3', title: 'Lost song $i', reason: 'EIO'),
  ],
);

const ExportFolder backupsFolder = ExportFolder(treeUri: fullBackupFolderUri, label: 'Backups');

/// Lets the database, the files and the animations go on.
Future<void> settleBackup(WidgetTester tester, [int times = 5]) async {
  for (var i = 0; i < times; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump(const Duration(milliseconds: 300));
  }
}

/// What Android's side still has to tell. The stream answers only in real time.
Future<FullBackupState?> untoldEnd(WidgetTester tester, FullBackupPhone phone) async {
  FullBackupState? state;
  await tester.runAsync(() async => state = await phone.jobs.states.first);
  return state;
}

/// Ends the messages' timers.
Future<void> closeBackupApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 10));
}
