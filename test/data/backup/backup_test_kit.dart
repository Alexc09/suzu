import 'package:drift/drift.dart';
import 'package:music_player/data/backup/backup_folder.dart';
import 'package:music_player/data/backup/backup_service.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/settings/backup_settings_store.dart';
import 'package:music_player/data/settings/key_value_settings.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/platform/fake_backup_folder_service.dart';
import 'package:music_player/platform/fake_sound_service.dart';

import '../test_kit.dart';

/// Shared setup for backup tests: one "phone" (an in-memory database, a settings file and a
/// backup folder) with a [BackupService] that runs its background work in place.
class BackupPhone {
  BackupPhone({
    FakeBackupFolderService? folderFiles,
    this.folderUri = 'content://tree/primary%3AMusic%2FBackups',
    Map<String, Object?> settings = const {},
    this.tuning = const BackupTuning(),
    DateTime? now,
  }) : folderFiles = folderFiles ?? FakeBackupFolderService(),
       store = InMemorySettingsStore(settings),
       clock = FixedClock(now ?? DateTime(2026, 12, 6, 9, 30)) {
    keyValues = KeyValueSettings(store);
    backupSettings = BackupSettingsStore(keyValues);
    folder = BackupFolder(this.folderFiles, backupSettings);
    service = BackupService(
      db: db,
      settings: keyValues,
      store: backupSettings,
      folder: folder,
      clock: clock.asClock,
      tuning: tuning,
      isPerPhoneSetting: isPerPhoneTestKey,
      sound: sound,
      appVersion: '1.0.0 (1)',
      runInBackground: <R>(work) async => await work(),
    );
  }

  final AppDatabase db = inMemoryDatabase();

  /// Kotlin's sound settings on this phone.
  final FakeSoundService sound = FakeSoundService();
  final FakeBackupFolderService folderFiles;
  final String folderUri;
  final InMemorySettingsStore store;
  final FixedClock clock;
  final BackupTuning tuning;
  late final KeyValueSettings keyValues;
  late final BackupSettingsStore backupSettings;
  late final BackupFolder folder;
  late final BackupService service;

  /// Picks [folderUri] as the backup folder.
  Future<void> pickFolder() async => backupSettings.save(
    (await backupSettings.read()).copyWith(folder: () => (treeUri: folderUri, label: 'Backups')),
  );

  Future<void> close() => db.close();
}

/// The per-phone keys these tests use: the backup store's own, and one made-up key.
bool isPerPhoneTestKey(String key) =>
    BackupSettingsStore.isPerPhoneKey(key) || key == 'onboardingFinished';

/// A playlist with [songIds] in order.
Future<int> seedPlaylist(AppDatabase db, String name, List<int> songIds) async {
  final id = await db
      .into(db.playlists)
      .insert(
        PlaylistsCompanion.insert(
          name: name,
          createdAt: DateTime.utc(2026, 1, 2),
          updatedAt: DateTime.utc(2026, 1, 3),
        ),
      );
  for (final (position, songId) in songIds.indexed) {
    await db
        .into(db.playlistSongs)
        .insert(PlaylistSongsCompanion.insert(playlistId: id, songId: songId, position: position));
  }
  return id;
}

/// Everything a restore brings back, in a form tests can compare across two phones: songs are
/// named by file name, never by id; times in UTC; a playlist's songs joined with " | ".
Future<Map<String, Object?>> userDataOf(AppDatabase db) async {
  final names = {for (final song in await db.select(db.songs).get()) song.id: song.fileName};
  final playlists = await (db.select(
    db.playlists,
  )..orderBy([(p) => OrderingTerm(expression: p.id)])).get();
  final entries =
      await (db.select(db.playlistSongs)..orderBy([
            (e) => OrderingTerm(expression: e.playlistId),
            (e) => OrderingTerm(expression: e.position),
          ]))
          .get();
  return {
    'playlists': [
      for (final p in playlists)
        (
          p.name,
          p.createdAt.toUtc(),
          p.updatedAt.toUtc(),
          [for (final e in entries.where((e) => e.playlistId == p.id)) names[e.songId]].join(' | '),
        ),
    ],
    'favourites': {
      for (final f in await db.select(db.favourites).get()) (names[f.songId], f.addedAt.toUtc()),
    },
    'ratings': {
      for (final r in await db.select(db.ratings).get())
        (names[r.songId], r.stars, r.ratedAt.toUtc()),
    },
    'plays': {
      for (final e in await db.select(db.playEvents).get())
        (names[e.songId], e.startedAt.toUtc(), e.playedMs, e.outcome, e.playKey),
    },
    'labelFixes': {
      for (final f in await db.select(db.labelFixes).get())
        (names[f.songId], f.field, f.action, f.value, f.createdAt.toUtc()),
    },
    'tagFamilyFixes': {
      for (final f in await db.select(db.tagFamilyFixes).get())
        (names[f.songId], f.family, f.action, f.value, f.createdAt.toUtc()),
    },
    'pins': [
      for (final p in await (db.select(
        db.pinnedLabels,
      )..orderBy([(p) => OrderingTerm(expression: p.position)])).get())
        (p.kind, p.label),
    ],
  };
}
