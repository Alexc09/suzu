import 'dart:io';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/analysis/analysis_running.dart';
import '../../../data/backup/backup_document.dart';
import '../../../data/backup/backup_file_exception.dart';
import '../../../data/backup/backup_file_names.dart';
import '../../../data/backup/backup_providers.dart';
import '../../../data/backup/backup_service.dart';
import '../../../data/chords/chords_settings.dart';
import '../../../data/lyrics/lyrics_settings.dart';
import '../../../data/playback/speed_pitch_controller.dart';
import '../../../data/settings/settings_providers.dart';
import '../../../platform/backup_folder_service.dart';
import '../../../platform/file_picker_service.dart';
import '../app_settings_view_model.dart';
import '../settings_ports.dart';
import 'backup_file_picker.dart';
import 'backup_view_model.dart';
import 'backup_wiring.dart';

/// What opening a backup file gave.
sealed class RestoreOpening {
  const RestoreOpening();
}

/// A readable backup: show "Restore this backup?".
class RestoreReady extends RestoreOpening {
  const RestoreReady(this.fileName, this.document, this.madeAt);
  final String fileName;
  final BackupDocument document;
  final DateTime madeAt;
}

/// Not a backup, damaged, or too new: show the wrong file sheet. Nothing was changed.
class RestoreWrongFile extends RestoreOpening {
  const RestoreWrongFile(this.fileName, this.problem);
  final String fileName;
  final BackupFileProblem problem;
}

/// The file could not be read (it went away, access was taken back, or the phone's storage is full).
class RestoreUnreadable extends RestoreOpening {
  const RestoreUnreadable(this.fileName);

  /// Null when Android's file picker itself failed.
  final String? fileName;
}

/// Restore from backup: open a backup, restore it, undo the restore. Every write refreshes the
/// settings the screens show, so a restore takes effect without restarting the app.
class RestoreActions {
  RestoreActions(this._ref);

  final Ref _ref;

  BackupService get _service => _ref.read(backupServiceProvider);

  Future<RestoreOpening> openFromFolder(FolderFile file) async {
    final maxBytes = _service.maxFileBytes;
    if (file.sizeBytes > maxBytes) {
      return RestoreWrongFile(file.name, BackupFileProblem.notABackup);
    }
    final String? copyPath;
    try {
      copyPath = await _ref.read(backupFolderProvider).copyFile(file.name, maxBytes: maxBytes);
    } on BackupFolderException catch (error) {
      debugPrint('Restore: $error');
      return RestoreUnreadable(file.name);
    }
    return _openCopy(copyPath, file.name, madeAt: backupTimeOf(file.name));
  }

  /// Reads the app's own copy of the backup [fileName] and deletes it. [copyPath] is null when the
  /// file is too big to be a backup.
  Future<RestoreOpening> _openCopy(String? copyPath, String fileName, {DateTime? madeAt}) async {
    if (copyPath == null) return RestoreWrongFile(fileName, BackupFileProblem.notABackup);
    try {
      final document = await _service.readFile(copyPath);
      return RestoreReady(fileName, document, madeAt ?? document.createdAt);
    } on BackupFileException catch (e) {
      return RestoreWrongFile(fileName, e.problem);
    } on FileSystemException catch (error) {
      debugPrint('Restore: $error');
      return RestoreUnreadable(fileName);
    } finally {
      _delete(copyPath);
    }
  }

  /// A copy that can't be deleted only takes room: the app's next start deletes it.
  static void _delete(String copyPath) {
    try {
      File(copyPath).deleteSync();
    } on FileSystemException catch (error) {
      debugPrint('Restore: could not delete the copy of the backup: $error');
    }
  }

  /// Opens Android's file picker; null when the user backs out.
  Future<RestoreOpening?> pickFile() async {
    final PickedBackupFile? picked;
    try {
      picked = await _ref.read(backupFilePickerProvider).pick(maxBytes: _service.maxFileBytes);
    } on PickedFileUnreadableException catch (error) {
      debugPrint('Restore: $error');
      return RestoreUnreadable(error.fileName);
    } on Exception catch (error) {
      debugPrint("Restore: Android's file picker failed: $error");
      return const RestoreUnreadable(null);
    }
    if (picked == null) return null;
    return _openCopy(picked.copyPath, picked.name);
  }

  Future<RestoreOutcome> restore(BackupDocument document) async {
    try {
      final outcome = await _service.restore(document);
      await _useRestoredAnalysis(outcome.addedAnalysisMediaStoreIds);
      return outcome;
    } finally {
      await _refreshAfterWrite();
    }
  }

  /// Adds the results of a file from the computer (`holdsOnlyResults`). No setting changes.
  Future<AddedResults> addResults(BackupDocument results) async {
    final added = await _service.addResults(results);
    await _useRestoredAnalysis(added.analysisMediaStoreIds);
    await _ref.read(backupViewModelProvider.notifier).refresh();
    return added;
  }

  /// Before the settings are read again: they may start the analysis.
  Future<void> _useRestoredAnalysis(List<int> mediaStoreIds) async {
    if (mediaStoreIds.isEmpty) return;
    try {
      await _ref.read(analysisControlsProvider).resultsRestored(mediaStoreIds);
    } on Exception catch (error) {
      // The restore itself is done. At worst the job analyses songs that were waiting already.
      debugPrint('Restore: the analysis job did not take the restored results: $error');
    }
  }

  Future<void> undo(RestoreOutcome outcome) async {
    try {
      await _service.undo(outcome);
    } finally {
      await _refreshAfterWrite();
    }
  }

  Future<void> _refreshAfterWrite() async {
    // A new KeyValueSettings reads the file again; stores built on it follow.
    _ref.invalidate(keyValueSettingsProvider);
    await _ref.read(appSettingsProvider.notifier).reloadSaved();
    _ref.invalidate(lyricsSettingsProvider);
    _ref.invalidate(speedPitchProvider);
    await _ref.read(chordsSettingsProvider.notifier).reloadSaved();
    _ref.read(settingsRestoredProvider)();
    await _ref.read(backupViewModelProvider.notifier).refresh();
  }
}

final restoreActionsProvider = Provider<RestoreActions>(RestoreActions.new);
