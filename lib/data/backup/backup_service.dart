import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:path/path.dart' as p;

import '../clock.dart';
import '../../platform/backup_folder_service.dart';
import '../../platform/sound_service.dart';
import '../config/tuning.dart';
import '../database/app_database.dart';
import '../playlist_import/playlist_importer.dart' show BackgroundRunner;
import '../logic/embedding_codec.dart';
import '../queries/backup_analysis_queries.dart';
import '../queries/backup_chords_queries.dart';
import '../queries/backup_queries.dart';
import '../queries/user_tables_queries.dart';
import '../settings/backup_settings_store.dart';
import '../settings/effects_store.dart';
import '../settings/key_value_settings.dart';
import 'backup_analysis.dart';
import 'backup_chords.dart';
import 'backup_content.dart';
import 'backup_document.dart';
import 'backup_file_names.dart';
import 'backup_file_writer.dart';
import 'backup_folder.dart';
import 'backup_restore_plan.dart';
import 'backup_song_matcher.dart';
import 'backup_zip.dart';

/// A backup saved in the folder.
typedef SavedBackup = ({String fileName, int sizeBytes, DateTime madeAt});

/// What [BackupService.backUpNow] did.
sealed class BackupAttempt {
  const BackupAttempt();
}

/// A new backup file is in the folder.
class BackupWritten extends BackupAttempt {
  const BackupWritten(this.saved);
  final SavedBackup saved;
}

/// No file was needed, so none was written.
class BackupSkipped extends BackupAttempt {
  const BackupSkipped(this.reason);
  final BackupSkipReason reason;
}

enum BackupSkipReason {
  /// The app holds nothing of the user's yet (`holdsUserData`).
  nothingToBackUp,

  /// The last backup the app saved holds the same and is still in the folder.
  unchanged,
}

/// What a restore did: what came back, what could not (songs not on this phone), and what Undo
/// needs.
class RestoreOutcome {
  const RestoreOutcome({
    required this.restored,
    required this.shown,
    required this.skips,
    required this.matchedBy,
    required this.addedPlayCount,
    required this.before,
    required this.tablesBefore,
    required this.addedPlayIds,
    this.addedAnalysisMediaStoreIds = const [],
    this.addedChordSongs = 0,
  });

  /// The restored backup.
  final BackupDocument restored;

  /// The counts of "What came back" that depend on which songs are here.
  final RestoredCounts shown;
  final RestoreSkips skips;
  final Map<SongMatchKind, int> matchedBy;

  /// Plays from the backup that were not in the history yet.
  final int addedPlayCount;

  /// How things were just before the restore.
  final BackupDocument before;

  /// The user's tables just before the restore, row by row: Undo puts these very rows back. Finding
  /// the songs of [before] again by path could give a song's stars to another one of that path.
  final UserTables tablesBefore;
  final List<int> addedPlayIds;

  /// The songs that got the backup's AI results. Undo leaves them: they are facts about the files,
  /// and making them again takes hours.
  final List<int> addedAnalysisMediaStoreIds;

  /// How many songs got the backup's chords. Undo leaves them too: Detailed takes minutes a song.
  final int addedChordSongs;
}

/// What [BackupService.addResults] added: the MediaStore ids of the songs that got AI results, and
/// how many songs got chords. Songs that had them already, or that aren't here, don't count.
typedef AddedResults = ({List<int> analysisMediaStoreIds, int chordSongs});

/// AI results for songs without any, with those songs' MediaStore ids by song id.
typedef _AnalysisToAdd = ({List<SongAnalysisRow> results, Map<int, int> mediaStoreIds});

/// Makes backups and restores them (docs/backup-format.md). [isPerPhoneSetting] names the
/// settings keys that belong to this phone: never saved in a backup and never replaced by a
/// restore. Screens refresh their own state after a restore.
class BackupService {
  BackupService({
    required this._db,
    required this._settings,
    required this._store,
    required this._folder,
    required this._clock,
    required this._tuning,
    required this._isPerPhoneSetting,
    required this._sound,
    required this._temporaryFolder,
    this._appVersion,
    this.runInBackground = Isolate.run,
  });

  final AppDatabase _db;
  final KeyValueSettings _settings;
  final BackupSettingsStore _store;
  final BackupFolder _folder;
  final Clock _clock;
  final BackupTuning _tuning;
  final bool Function(String key) _isPerPhoneSetting;

  /// The sound engine's per-output settings live in Kotlin, not in the settings file.
  final SoundService _sound;
  final String? _appVersion;

  /// Where a backup file is put together (Android's cache folder of the app).
  final Future<Directory> Function() _temporaryFolder;

  /// Zipping, unzipping and matching run away from the UI thread; tests may run them in place.
  final BackgroundRunner runInBackground;

  /// Everything a backup made now would hold, but the AI results and the saved chords.
  Future<BackupDocument> snapshot() async {
    final saved = await _settings.readAll();
    return _db.readBackupSnapshot(
      createdAt: _clock(),
      appVersion: _appVersion,
      settings: {
        for (final MapEntry(:key, :value) in saved.entries)
          if (!_isPerPhoneSetting(key)) key: value,
        // Always there: a missing key means a backup from before Your sounds.
        if (saved[EffectsStore.ownSoundsKey] is! List) EffectsStore.ownSoundsKey: const <Object?>[],
      },
      soundSettings: await _sound.exportSettings(),
    );
  }

  /// Saves a backup in the folder under a name no file has yet, notes the time, and deletes the
  /// oldest backups beyond `backup.keepCount`. Writes no file when the app holds nothing of the
  /// user's, or when the last backup it saved holds the same and is still in the folder; that
  /// counts as a backup for the schedule. Throws [BackupFolderNotChosenException] or
  /// `BackupFolderException`.
  Future<BackupAttempt> backUpNow() async {
    if (await _folder.chosen() == null) throw const BackupFolderNotChosenException();
    final attempt = await _saveUserData(await snapshot());
    switch (attempt) {
      case BackupWritten(:final saved):
        final settings = await _store.read();
        await _store.save(
          settings.copyWith(lastBackupAt: () => saved.madeAt, lastFailedAt: () => null),
        );
      case BackupSkipped(:final reason):
        // Unchanged: the folder was just listed and holds all of it, so an earlier failure is over.
        await _noteNoFileNeeded(isFailureOver: reason == BackupSkipReason.unchanged);
    }
    return attempt;
  }

  Future<void> _noteNoFileNeeded({bool isFailureOver = false}) async {
    final settings = await _store.read();
    await _store.save(
      settings.copyWith(
        lastCheckedAt: () => _clock(),
        lastFailedAt: isFailureOver ? () => null : null,
      ),
    );
  }

  /// Whether the last backup the app saved has [fingerprint] and is still in the folder (the
  /// user may have deleted it, or picked another folder).
  Future<bool> _isSavedAlready(String fingerprint) async {
    final last = await _store.readLastSaved();
    if (last == null || last.fingerprint != fingerprint) return false;
    return (await _folder.listFiles()).any((file) => file.name == last.fileName);
  }

  /// Saves [document] with the AI results and saved chords in the folder, if a file is needed.
  Future<BackupAttempt> _saveUserData(BackupDocument document, {bool isBeforeRestore = false}) =>
      _withFileWriter((writer) async {
        if (!await _orWriteFailed(() => _writeUserData(document, writer))) {
          return const BackupSkipped(BackupSkipReason.nothingToBackUp);
        }
        final fingerprint = await _orWriteFailed(writer.fingerprint);
        if (await _isSavedAlready(fingerprint)) {
          return const BackupSkipped(BackupSkipReason.unchanged);
        }
        final zip = await _orWriteFailed(() => writer.zip(modified: document.createdAt));
        return BackupWritten(
          await _save(
            document.createdAt,
            zip,
            fingerprint: fingerprint,
            isBeforeRestore: isBeforeRestore,
          ),
        );
      });

  /// Gives [use] the path of a backup file as [backUpNow] saves it, made even when it holds nothing of
  /// the user's. Nothing is saved or noted. [use] may move the file; what it leaves is deleted. Throws
  /// `BackupFolderException` when the file can't be written.
  Future<T> withUnsavedFile<T>(Future<T> Function(String path) use) async {
    final document = await snapshot();
    return _withFileWriter((writer) async {
      final zip = await _orWriteFailed(() async {
        await _writeUserData(document, writer, isEvenEmpty: true);
        return writer.zip(modified: document.createdAt);
      });
      return use(zip.path);
    });
  }

  /// The file is put together in a temporary folder, which is gone afterwards.
  Future<T> _withFileWriter<T>(Future<T> Function(BackupFileWriter writer) work) async {
    await deleteLeftovers();
    final folder = await _orWriteFailed(
      () async => (await _temporaryFolder()).createTempSync(_ownTemporaryPrefix),
    );
    try {
      return await work(BackupFileWriter(folder, runInBackground));
    } finally {
      await _deleteFolders([folder.path]);
    }
  }

  /// False when a backup would hold nothing of the user's: the document is then only written when
  /// [isEvenEmpty].
  Future<bool> _writeUserData(
    BackupDocument document,
    BackupFileWriter writer, {
    bool isEvenEmpty = false,
  }) async {
    final maxAnalysisBytes = _tuning.maxAnalysisBytes;
    final hasAnalysis = await writer.addAnalysis(
      _db.readBackupAnalysis(maxSongs: maxAnalysisBytes ~/ embeddingBytes),
      maxBytes: maxAnalysisBytes,
    );
    final maxChordsBytes = _tuning.maxChordsBytes;
    final hasChords = await writer.addChords(
      _db.readBackupChords(maxBytes: maxChordsBytes),
      maxBytes: maxChordsBytes,
    );
    final isWorthIt = holdsUserData(document, hasAnalysis: hasAnalysis, hasChords: hasChords);
    if (isWorthIt || isEvenEmpty) await writer.addDocument(document);
    return isWorthIt;
  }

  /// A temporary file that can't be written (the phone is full) is a backup that failed, as a file
  /// in the folder that can't be written.
  static Future<T> _orWriteFailed<T>(Future<T> Function() work) async {
    try {
      return await work();
    } on FileSystemException catch (error) {
      throw BackupFolderException(BackupFolderFailure.writeFailed, 'Temporary file: $error');
    }
  }

  static const String _temporaryPrefix = 'library-backup-';

  /// Names this process, so that [deleteLeftovers] knows a backup that is still being made, by the
  /// screen's engine or by the background job's.
  static final String _ownTemporaryPrefix = '$_temporaryPrefix$pid-';

  /// Deletes the temporary folders of backups that Android ended in the middle.
  Future<void> deleteLeftovers() async {
    try {
      await _deleteFolders([
        for (final entry in (await _temporaryFolder()).listSync())
          if (entry is Directory)
            if (p.basename(entry.path) case final name
                when name.startsWith(_temporaryPrefix) && !name.startsWith(_ownTemporaryPrefix))
              entry.path,
      ]);
    } on Exception catch (error) {
      debugPrint('Backup: could not look for old temporary files: $error');
    }
  }

  /// What can't be deleted only takes room, and is tried again at the next start.
  Future<void> _deleteFolders(List<String> paths) async {
    if (paths.isEmpty) return;
    try {
      await _deleteInBackground(runInBackground, paths);
    } on FileSystemException catch (error) {
      debugPrint('Backup: could not delete the temporary files: $error');
    }
  }

  static Future<void> _deleteInBackground(BackgroundRunner run, List<String> paths) => run(() {
    for (final path in paths) {
      Directory(path).deleteSync(recursive: true);
    }
  });

  Future<SavedBackup> _save(
    DateTime madeAt,
    ({String path, int sizeBytes}) zip, {
    required String fingerprint,
    required bool isBeforeRestore,
  }) async {
    final taken = {for (final file in await _folder.listFiles()) file.name};
    final name = await _folder.writeFileFrom(
      backupFileName(madeAt.toLocal(), takenNames: taken, isBeforeRestore: isBeforeRestore),
      zip.path,
    );
    await _store.saveLastSaved((fingerprint: fingerprint, fileName: name));
    // Not for a restore: the oldest backup may be the one being restored. The next backup tidies up.
    if (!isBeforeRestore) {
      final files = await _folder.listFiles();
      for (final old in backupFilesToDelete(files, keepCount: _tuning.keepCount)) {
        await _folder.deleteFile(old);
      }
    }
    return (fileName: name, sizeBytes: zip.sizeBytes, madeAt: madeAt);
  }

  /// Notes that a backup could not be saved (the "backup failed" state). On a full phone the note
  /// lasts only as long as the app runs.
  Future<void> noteBackupFailed() async {
    final settings = await _store.read();
    try {
      await _store.save(settings.copyWith(lastFailedAt: () => _clock()));
    } on FileSystemException catch (error) {
      debugPrint('Backup: the failure was not noted: $error');
    }
  }

  /// A bigger file is no backup, so it is not worth reading.
  int get maxFileBytes => _tuning.maxFileBytes;

  /// Reads the backup file at [path], which is never all in memory. Throws `BackupFileException`
  /// (not a backup, damaged, newer), and [FileSystemException] when it can't be read.
  Future<BackupDocument> readFile(String path) {
    final maxJsonBytes = _tuning.maxBackupJsonBytes;
    final maxAnalysisBytes = _tuning.maxAnalysisBytes;
    final maxChordsBytes = _tuning.maxChordsBytes;
    return runInBackground(
      () => decodeBackupFile(
        path,
        maxJsonBytes: maxJsonBytes,
        maxAnalysisBytes: maxAnalysisBytes,
        maxChordsBytes: maxChordsBytes,
      ),
    );
  }

  /// Replaces playlists, favourites, ratings, notes, tag fixes, pins, settings and sound settings
  /// with [backup]'s, adds its plays to the history, and gives songs without AI results or chords the
  /// backup's.
  /// How things were first is kept in the outcome for Undo, and
  /// saved in the folder too when one is picked. When it fails, playlists, settings and sound are
  /// as before.
  Future<RestoreOutcome> restore(BackupDocument backup) async {
    final before = await snapshot();
    final tablesBefore = await _db.readUserTables();
    await _saveBeforeRestore(before);
    try {
      return await _replaceWith(backup, before: before, tablesBefore: tablesBefore);
    } on Object {
      await _putSettingsBack(before);
      rethrow;
    }
  }

  /// The sound and the tables change last, the tables together with the settings: when one of them
  /// can't be saved, SQLite takes the tables back by itself.
  Future<RestoreOutcome> _replaceWith(
    BackupDocument backup, {
    required BackupDocument before,
    required UserTables tablesBefore,
  }) async {
    final songs = await _db.matchableSongs();
    final match = await _matchSongs(backup.songs, songs);
    final (:plan, :skips) = planRestore(backup, match);
    // These only fill gaps, so they go first: when the app is ended in the middle, the playlists are
    // still the old ones and show that the backup is not restored.
    final addedAnalysis = await _restoreAnalysis(backup.analysis, songs);
    final addedChordSongs = await _restoreChords(backup.chords, songs);
    // Before the tables: Kotlin refuses settings it can't read.
    if (backup.soundSettings case final sound?) await _sound.importSettings(sound);
    final addedPlayIds = await _db.transaction(() async {
      final added = await _db.applyRestorePlan(plan);
      if (backup.settings case final restored?) await _replaceSettings(restored);
      return added;
    });
    return RestoreOutcome(
      restored: backup,
      shown: plan.countsShownWith({
        for (final song in songs)
          if (!song.isMissing) song.id,
      }),
      skips: skips,
      matchedBy: {for (final kind in SongMatchKind.values) kind: match.countOf(kind)},
      addedPlayCount: addedPlayIds.length,
      before: before,
      tablesBefore: tablesBefore,
      addedPlayIds: addedPlayIds,
      addedAnalysisMediaStoreIds: addedAnalysis,
      addedChordSongs: addedChordSongs,
    );
  }

  /// Gives songs without AI results or chords those of [results], a file that `holdsOnlyResults`.
  /// Nothing of the user's is read or replaced, so there is no copy from before and no Undo: a copy of
  /// an earlier restore stays the last one. All or nothing, unlike in [restore]: when a part can't be
  /// saved it throws, and no song got anything.
  Future<AddedResults> addResults(BackupDocument results) async {
    final songs = await _db.matchableSongs();
    final analysis = await _analysisToAdd(results.analysis, songs);
    final chords = await _chordsToAdd(results.chords, songs);
    return _db.transaction(
      () async => (
        analysisMediaStoreIds: await _addAnalysis(analysis),
        chordSongs: await _addChords(chords, songs),
      ),
    );
  }

  /// Fills in the AI results of [songs] that have none. A problem here never undoes or stops the
  /// rest of the restore: those songs are analysed again. Returns the MediaStore ids of the songs
  /// that got results.
  Future<List<int>> _restoreAnalysis(BackupAnalysis? analysis, List<MatchableSong> songs) async {
    try {
      return await _addAnalysis(await _analysisToAdd(analysis, songs));
    } on Exception catch (error, stack) {
      debugPrint('Restore: the AI results could not be saved: $error\n$stack');
      return const [];
    }
  }

  /// Fills in the saved chords of [songs] that have none of that model. Undo leaves them, as it does
  /// the AI results. A problem here never undoes or stops the rest of the restore. Returns how many
  /// songs got chords.
  Future<int> _restoreChords(BackupChords? chords, List<MatchableSong> songs) async {
    try {
      return await _addChords(await _chordsToAdd(chords, songs), songs);
    } on Exception catch (error, stack) {
      debugPrint('Restore: the chords could not be saved: $error\n$stack');
      return 0;
    }
  }

  /// The results of [analysis] for those of [songs] that have none. The player already has their
  /// loudness then: once a row says it is measured, nothing measures the song again.
  Future<_AnalysisToAdd> _analysisToAdd(BackupAnalysis? analysis, List<MatchableSong> songs) async {
    if (analysis == null) {
      return (results: const <SongAnalysisRow>[], mediaStoreIds: const <int, int>{});
    }
    final placeBySongId = await _matchAnalysis([
      for (final song in analysis.songs) song.song,
    ], songs);
    final mediaStoreIds = await _db.presentSongsWithoutAnalysis();
    final results = [
      for (final MapEntry(key: songId, value: place) in placeBySongId.entries)
        if (mediaStoreIds.containsKey(songId))
          analysis.songs[place].result.copyWith(songId: songId),
    ];
    if (results.isNotEmpty) {
      await _sound.saveMeasuredLoudness({
        for (final result in results) mediaStoreIds[result.songId]!: ?result.loudnessLufs,
      });
    }
    return (results: results, mediaStoreIds: mediaStoreIds);
  }

  /// Returns the MediaStore ids of the songs that got results.
  Future<List<int>> _addAnalysis(_AnalysisToAdd analysis) async {
    if (analysis.results.isEmpty) return const [];
    return [
      for (final songId in await _db.addMissingAnalysis(analysis.results))
        analysis.mediaStoreIds[songId]!,
    ];
  }

  /// The chords in [chords] of songs that are here, also of those that have chords already.
  Future<List<SongChordsRow>> _chordsToAdd(BackupChords? chords, List<MatchableSong> songs) async {
    if (chords == null) return const [];
    final placeBySongId = await _matchAnalysis([for (final song in chords.songs) song.song], songs);
    return [
      for (final MapEntry(key: songId, value: place) in placeBySongId.entries)
        for (final result in chords.songs[place].results) result.copyWith(songId: songId),
    ];
  }

  /// Returns how many songs got chords.
  Future<int> _addChords(List<SongChordsRow> results, List<MatchableSong> songs) async {
    if (results.isEmpty) return 0;
    return _db.addMissingChords(results, {for (final song in songs) song.id: song.durationMs});
  }

  Future<Map<int, int>> _matchAnalysis(List<BackupSongKey> keys, List<MatchableSong> songs) {
    final present = songs.where((song) => !song.isMissing).toList();
    final tolerance = _tuning.restoreDurationToleranceSeconds;
    return runInBackground(
      () => matchBackupAnalysis(keys, present, durationToleranceSeconds: tolerance),
    );
  }

  /// On its own, so the work sent to the isolate holds only its arguments: next to a closure that
  /// uses this service it would hold the database too, which can't be sent.
  Future<BackupSongMatch> _matchSongs(List<BackupSongKey> keys, List<MatchableSong> songs) {
    final tolerance = _tuning.restoreDurationToleranceSeconds;
    return runInBackground(
      () =>
          matchBackupSongs(keys, songs, durationToleranceSeconds: tolerance, isPresentFirst: true),
    );
  }

  /// No copy when the app holds nothing of the user's (there is nothing to lose), or when the
  /// last backup the app saved holds the same and is still in the folder (that file is the copy).
  Future<void> _saveBeforeRestore(BackupDocument before) async {
    if (await _folder.chosen() == null) return;
    try {
      await _saveUserData(before, isBeforeRestore: true);
    } on Exception {
      // The copy in the folder is a second way back. Undo restore works from [before] in
      // memory, so a full phone or a folder that can't be written does not stop the restore.
    }
  }

  /// Puts back how things were before [outcome]'s restore: the same tables and settings, and
  /// the plays it added taken out again. When it fails, everything is still as restored.
  Future<void> undo(RestoreOutcome outcome) async {
    final before = outcome.before;
    final restored = await snapshot();
    try {
      if (before.soundSettings case final sound?) await _sound.importSettings(sound);
      await _db.transaction(() async {
        await _db.replaceUserTables(outcome.tablesBefore);
        await _db.deletePlayEvents(outcome.addedPlayIds);
        if (before.settings case final settings?) await _replaceSettings(settings);
      });
    } on Object {
      await _putSettingsBack(restored);
      rethrow;
    }
  }

  /// After a restore or an undo that failed: the settings and the sound of [before]. Each on its
  /// own, because what made it fail (a full phone) can stop one of them too.
  Future<void> _putSettingsBack(BackupDocument before) async {
    Future<void> tried(Future<void> Function() putBack) async {
      try {
        await putBack();
      } on Exception catch (error) {
        debugPrint('The settings from before could not be put back: $error');
      }
    }

    if (before.settings case final settings?) await tried(() => _replaceSettings(settings));
    if (before.soundSettings case final sound?) await tried(() => _sound.importSettings(sound));
  }

  /// [restored] without per-phone keys, plus this phone's own per-phone keys as they are. Your sounds
  /// stay too when [restored] has none to put in their place (a backup from before them).
  Future<void> _replaceSettings(Map<String, Object?> restored) async {
    final current = await _settings.readAll();
    final hasOwnSounds = restored[EffectsStore.ownSoundsKey] is List;
    bool staysAsItIs(String key) =>
        _isPerPhoneSetting(key) || (key == EffectsStore.ownSoundsKey && !hasOwnSounds);
    await _settings.replaceAll({
      for (final MapEntry(:key, :value) in restored.entries)
        if (!staysAsItIs(key)) key: value,
      for (final MapEntry(:key, :value) in current.entries)
        if (staysAsItIs(key)) key: value,
    });
  }
}
