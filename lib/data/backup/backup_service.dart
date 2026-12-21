import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint;

import '../clock.dart';
import '../../platform/sound_service.dart';
import '../config/tuning.dart';
import '../database/app_database.dart';
import '../playlist_import/playlist_importer.dart' show BackgroundRunner;
import '../logic/embedding_codec.dart';
import '../queries/backup_analysis_queries.dart';
import '../queries/backup_chords_queries.dart';
import '../queries/backup_queries.dart';
import '../settings/backup_settings_store.dart';
import '../settings/effects_store.dart';
import '../settings/key_value_settings.dart';
import 'backup_analysis.dart';
import 'backup_chords.dart';
import 'backup_content.dart';
import 'backup_document.dart';
import 'backup_file_names.dart';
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
  final List<int> addedPlayIds;

  /// The songs that got the backup's AI results. Undo leaves them: they are facts about the files,
  /// and making them again takes hours.
  final List<int> addedAnalysisMediaStoreIds;

  /// How many songs got the backup's chords. Undo leaves them too: Detailed takes minutes a song.
  final int addedChordSongs;
}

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
    final document = await snapshot();
    final encoded = await _encodeUserData(document);
    if (encoded == null) {
      await _noteNoFileNeeded();
      return const BackupSkipped(BackupSkipReason.nothingToBackUp);
    }
    if (await _isSavedAlready(encoded.fingerprint)) {
      // The folder was just listed and holds all of it, so an earlier failure is over.
      await _noteNoFileNeeded(isFailureOver: true);
      return const BackupSkipped(BackupSkipReason.unchanged);
    }
    final saved = await _save(document.createdAt, encoded);
    final settings = await _store.read();
    await _store.save(
      settings.copyWith(lastBackupAt: () => saved.madeAt, lastFailedAt: () => null),
    );
    return BackupWritten(saved);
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

  /// The backup file of [document] with the AI results and saved chords, or null when it would
  /// hold nothing of the user's.
  Future<EncodedBackup?> _encodeUserData(BackupDocument document) async {
    final maxBytes = _tuning.maxAnalysisBytes;
    final analysis = await _db.readBackupAnalysis(maxSongs: maxBytes ~/ embeddingBytes);
    final maxChordsBytes = _tuning.maxChordsBytes;
    final chords = await _db.readBackupChords(maxBytes: maxChordsBytes);
    if (!holdsUserData(document, analysis: analysis, chords: chords)) return null;
    return runInBackground(
      () => encodeBackup(
        document,
        analysis: analysis,
        maxAnalysisBytes: maxBytes,
        chords: chords,
        maxChordsBytes: maxChordsBytes,
      ),
    );
  }

  Future<SavedBackup> _save(
    DateTime madeAt,
    EncodedBackup encoded, {
    bool isBeforeRestore = false,
  }) async {
    final bytes = encoded.bytes;
    final taken = {for (final file in await _folder.listFiles()) file.name};
    final name = await _folder.writeFile(
      backupFileName(madeAt.toLocal(), takenNames: taken, isBeforeRestore: isBeforeRestore),
      bytes,
    );
    await _store.saveLastSaved((fingerprint: encoded.fingerprint, fileName: name));
    // Not for a restore: the oldest backup may be the one being restored. The next backup tidies up.
    if (!isBeforeRestore) {
      final files = await _folder.listFiles();
      for (final old in backupFilesToDelete(files, keepCount: _tuning.keepCount)) {
        await _folder.deleteFile(old);
      }
    }
    return (fileName: name, sizeBytes: bytes.length, madeAt: madeAt);
  }

  /// Notes that a backup could not be saved (the "backup failed" state).
  Future<void> noteBackupFailed() async {
    final settings = await _store.read();
    await _store.save(settings.copyWith(lastFailedAt: () => _clock()));
  }

  /// Reads a backup file's bytes. Throws `BackupFileException` (not a backup, damaged, newer).
  Future<BackupDocument> read(Uint8List bytes) {
    final maxJsonBytes = _tuning.maxBackupJsonBytes;
    final maxAnalysisBytes = _tuning.maxAnalysisBytes;
    final maxChordsBytes = _tuning.maxChordsBytes;
    return runInBackground(
      () => decodeBackupZip(
        bytes,
        maxJsonBytes: maxJsonBytes,
        maxAnalysisBytes: maxAnalysisBytes,
        maxChordsBytes: maxChordsBytes,
      ),
    );
  }

  /// Replaces playlists, favourites, ratings, tag fixes, pins, settings and sound settings with
  /// [backup]'s, adds its plays to the history, and gives songs without AI results or chords the
  /// backup's.
  /// How things were first is kept in the outcome for Undo, and
  /// saved in the folder too when one is picked.
  Future<RestoreOutcome> restore(BackupDocument backup) async {
    final before = await snapshot();
    await _saveBeforeRestore(before);
    // Sound first: Kotlin refuses settings it can't read before anything else has changed.
    if (backup.soundSettings case final sound?) await _sound.importSettings(sound);
    final songs = await _db.matchableSongs();
    final match = await _matchSongs(backup.songs, songs, isPresentFirst: true);
    final (:plan, :skips) = planRestore(backup, match);
    final addedPlayIds = await _db.applyRestorePlan(plan);
    if (backup.settings case final restored?) await _replaceSettings(restored);
    final addedAnalysis = await _restoreAnalysis(backup.analysis, songs);
    final addedChordSongs = await _restoreChords(backup.chords, songs);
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
      addedPlayIds: addedPlayIds,
      addedAnalysisMediaStoreIds: addedAnalysis,
      addedChordSongs: addedChordSongs,
    );
  }

  /// Fills in the AI results of [songs] that have none. A problem here never undoes or stops the
  /// rest of the restore: those songs are analysed again. Returns the MediaStore ids of the songs
  /// that got results.
  Future<List<int>> _restoreAnalysis(BackupAnalysis? analysis, List<MatchableSong> songs) async {
    if (analysis == null) return const [];
    try {
      final placeBySongId = await _matchAnalysis([
        for (final song in analysis.songs) song.song,
      ], songs);
      final mediaStoreIds = await _db.presentSongsWithoutAnalysis();
      final added = [
        for (final MapEntry(key: songId, value: place) in placeBySongId.entries)
          if (mediaStoreIds.containsKey(songId))
            analysis.songs[place].result.copyWith(songId: songId),
      ];
      // The player's own copy first: once a row says its loudness is measured, nothing measures
      // the song again.
      if (added.isNotEmpty) {
        await _sound.saveMeasuredLoudness({
          for (final result in added) mediaStoreIds[result.songId]!: ?result.loudnessLufs,
        });
      }
      await _db.addMissingAnalysis(added);
      return [for (final result in added) mediaStoreIds[result.songId]!];
    } on Exception catch (error, stack) {
      debugPrint('Restore: the AI results could not be saved: $error\n$stack');
      return const [];
    }
  }

  /// Fills in the saved chords of [songs] that have none of that model. Undo leaves them, as it does
  /// the AI results. A problem here never undoes or stops the rest of the restore. Returns how many
  /// songs got chords.
  Future<int> _restoreChords(BackupChords? chords, List<MatchableSong> songs) async {
    if (chords == null) return 0;
    try {
      final placeBySongId = await _matchAnalysis([
        for (final song in chords.songs) song.song,
      ], songs);
      return await _db.addMissingChords(
        [
          for (final MapEntry(key: songId, value: place) in placeBySongId.entries)
            for (final result in chords.songs[place].results) result.copyWith(songId: songId),
        ],
        {for (final song in songs) song.id: song.durationMs},
      );
    } on Exception catch (error, stack) {
      debugPrint('Restore: the chords could not be saved: $error\n$stack');
      return 0;
    }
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
  Future<BackupSongMatch> _matchSongs(
    List<BackupSongKey> keys,
    List<MatchableSong> songs, {
    bool isPresentFirst = false,
  }) {
    final tolerance = _tuning.restoreDurationToleranceSeconds;
    return runInBackground(
      () => matchBackupSongs(
        keys,
        songs,
        durationToleranceSeconds: tolerance,
        isPresentFirst: isPresentFirst,
      ),
    );
  }

  /// No copy when the app holds nothing of the user's (there is nothing to lose), or when the
  /// last backup the app saved holds the same and is still in the folder (that file is the copy).
  Future<void> _saveBeforeRestore(BackupDocument before) async {
    if (await _folder.chosen() == null) return;
    final encoded = await _encodeUserData(before);
    if (encoded == null) return;
    try {
      if (await _isSavedAlready(encoded.fingerprint)) return;
      await _save(before.createdAt, encoded, isBeforeRestore: true);
    } on Exception {
      // The copy in the folder is a second way back. Undo restore works from [before] in
      // memory, so a folder that can't be written does not stop the restore.
    }
  }

  /// Puts back how things were before [outcome]'s restore: the same tables and settings, and
  /// the plays it added taken out again.
  Future<void> undo(RestoreOutcome outcome) async {
    final before = outcome.before;
    final songs = await _db.matchableSongs();
    final match = await _matchSongs(before.songs, songs);
    final (:plan, skips: _) = planRestore(before, match);
    await _db.transaction(() async {
      await _db.applyRestorePlan(
        RestorePlan(
          playlists: plan.playlists,
          favourites: plan.favourites,
          ratings: plan.ratings,
          labelFixes: plan.labelFixes,
          tagFamilyFixes: plan.tagFamilyFixes,
          pinnedLabels: plan.pinnedLabels,
          smartPlaylists: plan.smartPlaylists,
          chordPicks: plan.chordPicks,
        ),
      );
      await _db.deletePlayEvents(outcome.addedPlayIds);
    });
    if (before.settings case final settings?) await _replaceSettings(settings);
    if (before.soundSettings case final sound?) await _sound.importSettings(sound);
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
