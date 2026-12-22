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
    if (file.sizeBytes > _service.maxFileBytes) {
      return RestoreWrongFile(file.name, BackupFileProblem.notABackup);
    }
    try {
      final bytes = await _ref.read(backupFolderProvider).readFile(file.name);
      final document = await _service.read(bytes);
      return RestoreReady(file.name, document, backupTimeOf(file.name) ?? document.createdAt);
    } on BackupFileException catch (e) {
      return RestoreWrongFile(file.name, e.problem);
    } on BackupFolderException {
      return RestoreUnreadable(file.name);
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
    final bytes = picked.bytes;
    if (bytes == null) return RestoreWrongFile(picked.name, BackupFileProblem.notABackup);
    try {
      final document = await _service.read(bytes);
      return RestoreReady(picked.name, document, document.createdAt);
    } on BackupFileException catch (e) {
      return RestoreWrongFile(picked.name, e.problem);
    }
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
