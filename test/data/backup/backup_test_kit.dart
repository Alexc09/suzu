import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart' show TestFailure, addTearDown;
import 'package:music_player/data/backup/backup_codec.dart';
import 'package:music_player/data/backup/backup_document.dart';
import 'package:music_player/data/backup/backup_file_writer.dart';
import 'package:music_player/data/backup/backup_folder.dart';
import 'package:music_player/data/backup/backup_service.dart';
import 'package:music_player/data/backup/backup_zip.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/embedding_codec.dart';
import 'package:music_player/data/playlist_import/playlist_importer.dart' show BackgroundRunner;
import 'package:music_player/data/queries/backup_analysis_queries.dart';
import 'package:music_player/data/queries/backup_chords_queries.dart';
import 'package:music_player/data/settings/backup_settings_store.dart';
import 'package:music_player/data/settings/key_value_settings.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/platform/fake_backup_folder_service.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/sound_service.dart';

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
    service = serviceWith(<R>(work) async => await work());
  }

  /// A service that runs its background work with [runInBackground].
  BackupService serviceWith(
    BackgroundRunner runInBackground, {
    KeyValueSettings? settings,
    SoundService? sound,
  }) => BackupService(
    db: db,
    settings: settings ?? keyValues,
    store: backupSettings,
    folder: folder,
    clock: clock.asClock,
    tuning: tuning,
    isPerPhoneSetting: isPerPhoneTestKey,
    sound: sound ?? this.sound,
    temporaryFolder: () async => temporaryFolder,
    appVersion: '1.0.0 (1)',
    runInBackground: runInBackground,
  );

  final AppDatabase db = inMemoryDatabase();

  /// Where backup files are put together: this phone's own folder on the disk.
  final Directory temporaryFolder = Directory.systemTemp.createTempSync('backup-test-');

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

  /// What the file [fileName] in the backup folder holds.
  Uint8List savedBytes(String fileName) => folderFiles.filesByFolder[folderUri]![fileName]!.bytes;

  Future<void> close() async {
    await db.close();
    if (temporaryFolder.existsSync()) temporaryFolder.deleteSync(recursive: true);
  }
}

/// A folder on the disk where one test puts its backup files together.
Directory temporaryFolderOfTest() {
  final folder = Directory.systemTemp.createTempSync('backup-test-');
  addTearDown(() => folder.deleteSync(recursive: true));
  return folder;
}

/// A backup file that holds only [document]: without AI results and chords.
Uint8List encodeBackupZip(BackupDocument document) => ZipEncoder().encodeBytes(
  Archive()
    ..add(ArchiveFile.bytes(backupEntryName, utf8.encode(jsonEncode(backupToJson(document))))),
  modified: document.createdAt,
);

/// Reads a backup given as bytes, through a file, as the app does.
extension ReadBackupBytes on BackupService {
  Future<BackupDocument> read(Uint8List bytes) => readFile(fileInTestFolder(bytes));
}

/// A file with [bytes] in a folder of its own, for one test.
String fileInTestFolder(List<int> bytes) =>
    (File('${temporaryFolderOfTest().path}/backup.zip')..writeAsBytesSync(bytes)).path;

/// The file a backup wrote; fails the test when it wrote none.
extension WrittenBackup on BackupAttempt {
  SavedBackup get written => switch (this) {
    BackupWritten(:final saved) => saved,
    BackupSkipped(:final reason) => throw TestFailure('No backup file was written: $reason'),
  };
}

/// Every row of every table, as SQLite has it.
Future<Map<String, List<Map<String, Object?>>>> allTablesOf(AppDatabase db) async => {
  for (final table in db.allTables)
    table.actualTableName: [
      for (final row
          in await db.customSelect('SELECT * FROM "${table.actualTableName}" ORDER BY rowid').get())
        row.data,
    ],
};

/// The file Suzu's computer program makes from the AI results and chords in [db]: a backup that holds
/// nothing else, put together by the same writer.
Future<Uint8List> resultsFileOf(AppDatabase db) async {
  final writer = BackupFileWriter(temporaryFolderOfTest(), <R>(work) async => await work());
  const tuning = BackupTuning();
  await writer.addAnalysis(
    db.readBackupAnalysis(maxSongs: 1000),
    maxBytes: tuning.maxAnalysisBytes,
  );
  await writer.addChords(
    db.readBackupChords(maxBytes: tuning.maxChordsBytes),
    maxBytes: tuning.maxChordsBytes,
  );
  final createdAt = DateTime(2026, 12, 5, 21, 30);
  await writer.addDocument(BackupDocument(createdAt: createdAt));
  return File((await writer.zip(modified: createdAt)).path).readAsBytesSync();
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
    'notes': {
      for (final n in await db.select(db.songNotes).get())
        (names[n.songId], n.words, n.writtenAt.toUtc()),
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

/// A made-up embedding of the real size.
Uint8List madeUpEmbedding(int seed) {
  final random = Random(seed);
  return encodeEmbedding(
    Float32List.fromList([for (var i = 0; i < embeddingSize; i++) random.nextDouble() * 2 - 1]),
  );
}

/// Made-up AI results with every column filled in, and values a rounded copy would lose.
SongAnalysisRow fullResult(int songId) => SongAnalysisRow(
  songId: songId,
  source: AnalysisSource.phone,
  style1: 'Pop---K-pop',
  style1Score: 0.1 + 0.2,
  style2: 'Rock---Indie Rock',
  style2Score: 1 / 3,
  style3: 'Jazz---Fusion',
  style3Score: 1e-17,
  hasVocals: true,
  voiceProbability: 0.8765432109876543,
  languageCode: 'ko',
  languageProbability: 0.9,
  languageVersion: 2,
  bpm: 127.99999999999999,
  bpmConfidence: 3.5,
  musicalKey: 'Eb major',
  keyStrength: 0.7,
  tempoKeyVersion: 3,
  loudnessLufs: -9.123456789,
  loudnessVersion: 1,
  danceability: 0.5,
  moodHappy: 0.25,
  moodSad: 1,
  moodRelaxed: 0,
  moodAggressive: 0.125,
  soundParty: 0.6,
  soundAcoustic: 0.4,
  soundElectronic: 0.3,
  instrumentScoresJson: '{"piano":0.971,"drums":1.0}',
  embedding: madeUpEmbedding(7),
  analysedAt: DateTime(2026, 3, 4, 5, 6, 7),
);

/// Made-up AI results with every optional column empty: parts not worked out yet.
SongAnalysisRow bareResult(int songId) => SongAnalysisRow(
  songId: songId,
  source: AnalysisSource.imported,
  hasVocals: false,
  voiceProbability: 0.1,
  languageVersion: 0,
  tempoKeyVersion: 0,
  loudnessVersion: 0,
  danceability: 0.2,
  moodHappy: 0.3,
  moodSad: 0.4,
  moodRelaxed: 0.5,
  moodAggressive: 0.6,
  embedding: madeUpEmbedding(8),
  analysedAt: DateTime(2026, 1, 2),
);
