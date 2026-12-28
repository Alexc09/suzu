import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/backup/backup_file_names.dart';
import '../../../data/backup/backup_folder.dart';
import '../../../data/backup/backup_providers.dart';
import '../../../data/backup/backup_schedule.dart';
import '../../../data/backup/backup_service.dart';
import '../../../data/backup/full_backup_file_names.dart';
import '../../../data/providers.dart';
import '../../../data/queries/backup_queries.dart';
import '../../../data/settings/backup_settings_store.dart';
import '../../../data/settings/settings_providers.dart';
import '../../../data/sound/effects_controller.dart' show effectsStoreProvider;
import '../../../platform/backup_folder_service.dart';
import '../../../platform/providers.dart';
import '../settings_ports.dart';
import 'backup_wiring.dart';

/// Settings › Backup: the backup settings, the backups in the folder and the counts.
@immutable
class BackupState {
  const BackupState({
    this.settings = const BackupSettings(),
    this.isLoaded = false,
    this.backups = const [],
    this.allBackups = const [],
    this.isFolderUnavailable = false,
    this.counts,
    this.ownSoundCount,
    this.isBackingUp = false,
  });

  final BackupSettings settings;
  final bool isLoaded;

  /// The app's backups in the folder, newest first.
  final List<FolderFile> backups;

  /// [backups] and the ones with songs in them, newest first.
  final List<FolderFile> allBackups;

  /// The folder could not be listed (gone, or access taken back).
  final bool isFolderUnavailable;

  /// What a backup made now would hold; null until counted.
  final BackupCounts? counts;

  /// As [counts], for Your sounds, which are in the settings file.
  final int? ownSoundCount;
  final bool isBackingUp;

  /// The "backup failed" state: the last backup could not be saved, or the folder is gone.
  bool get hasFailed => hasLastBackupFailed || isFolderUnavailable;

  /// The Settings row's "Last backup failed" (known without listing the folder).
  bool get hasLastBackupFailed => settings.lastFailedAt != null;

  BackupState copyWith({
    BackupSettings? settings,
    bool? isLoaded,
    List<FolderFile>? backups,
    List<FolderFile>? allBackups,
    bool? isFolderUnavailable,
    BackupCounts? counts,
    int? ownSoundCount,
    bool? isBackingUp,
  }) => BackupState(
    settings: settings ?? this.settings,
    isLoaded: isLoaded ?? this.isLoaded,
    backups: backups ?? this.backups,
    allBackups: allBackups ?? this.allBackups,
    isFolderUnavailable: isFolderUnavailable ?? this.isFolderUnavailable,
    counts: counts ?? this.counts,
    ownSoundCount: ownSoundCount ?? this.ownSoundCount,
    isBackingUp: isBackingUp ?? this.isBackingUp,
  );

  @override
  bool operator ==(Object other) =>
      other is BackupState &&
      other.settings == settings &&
      other.isLoaded == isLoaded &&
      listEquals(other.backups, backups) &&
      listEquals(other.allBackups, allBackups) &&
      other.isFolderUnavailable == isFolderUnavailable &&
      other.counts == counts &&
      other.ownSoundCount == ownSoundCount &&
      other.isBackingUp == isBackingUp;

  @override
  int get hashCode => Object.hash(
    settings,
    isLoaded,
    Object.hashAll(backups),
    Object.hashAll(allBackups),
    isFolderUnavailable,
    counts,
    ownSoundCount,
    isBackingUp,
  );
}

/// What "Back up now" did.
sealed class BackupNowResult {
  const BackupNowResult();
}

class BackupSaved extends BackupNowResult {
  const BackupSaved(this.fileName, this.folderLabel);
  final String fileName;
  final String folderLabel;
}

/// No file was written: the app holds nothing of the user's yet.
class BackupNothingToSave extends BackupNowResult {
  const BackupNothingToSave();
}

/// No file was written: nothing changed since the last backup, which is still in the folder.
class BackupUnchanged extends BackupNowResult {
  const BackupUnchanged();
}

/// A backup is being made already; this tap does nothing.
class BackupAlreadyRunning extends BackupNowResult {
  const BackupAlreadyRunning();
}

/// The user backed out of the folder picker; nothing was saved.
class BackupFolderNotPicked extends BackupNowResult {
  const BackupFolderNotPicked();
}

class BackupNotSaved extends BackupNowResult {
  const BackupNotSaved(this.folderLabel);
  final String folderLabel;
}

/// Where the folder picker starts the first time (design: Music/Backups).
const String suggestedBackupFolder = 'Music/Backups';

class BackupViewModel extends Notifier<BackupState> {
  /// How often the user changed a setting, so a slow reading knows that its settings are old.
  int _changeCount = 0;

  int _refreshCount = 0;

  /// The newest [refresh] on show: an older one that ends after it is out of date.
  int _shownRefresh = 0;

  /// Reads only the settings (for the Settings row); the pages call [refresh] for the rest.
  @override
  BackupState build() {
    unawaited(_loadSettings());
    return const BackupState();
  }

  Future<void> _loadSettings() async {
    final changesBefore = _changeCount;
    final settings = await _store.read();
    if (ref.mounted) state = state.copyWith(settings: _withChangesSince(changesBefore, settings));
  }

  BackupSettingsStore get _store => ref.read(backupSettingsStoreProvider);

  /// Reads the settings, lists the folder and counts what a backup holds.
  Future<void> refresh() async {
    final number = ++_refreshCount;
    final changesBefore = _changeCount;
    final settings = await _store.read();
    final counts = await ref.read(databaseProvider).backupCounts();
    final ownSounds = await ref.read(effectsStoreProvider).readOwnSounds();
    var files = const <FolderFile>[];
    var isUnavailable = false;
    if (settings.folder != null) {
      try {
        files = await ref.read(backupFolderProvider).listFiles();
      } on BackupFolderException {
        isUnavailable = true;
      }
    }
    if (!ref.mounted || number < _shownRefresh) return;
    _shownRefresh = number;
    final settingsNow = _withChangesSince(changesBefore, settings);
    // Another folder was picked meanwhile: its own refresh lists it.
    final isListedFolder = settingsNow.folder == settings.folder;
    state = state.copyWith(
      settings: settingsNow,
      isLoaded: true,
      backups: isListedFolder ? backupFilesNewestFirst(files) : null,
      allBackups: isListedFolder ? allBackupFilesNewestFirst(files) : null,
      isFolderUnavailable: isListedFolder ? isUnavailable : null,
      counts: counts,
      ownSoundCount: ownSounds.all.length,
    );
  }

  /// [read] with the user's choices on show, when one was made after [changesBefore].
  BackupSettings _withChangesSince(int changesBefore, BackupSettings read) =>
      _changeCount == changesBefore ? read : _withChoicesOf(state.settings, read);

  /// [saved] with the folder, the switch and the interval of [choices].
  static BackupSettings _withChoicesOf(BackupSettings choices, BackupSettings saved) =>
      saved.copyWith(
        folder: () => choices.folder,
        isAutomatic: choices.isAutomatic,
        interval: choices.interval,
      );

  /// Shows and saves the user's choices. The times of the last backup stay as saved: a backup may
  /// have been made since [settings] was read.
  Future<void> _saveSettings(BackupSettings settings, {bool isFailureOver = false}) async {
    _changeCount++;
    state = state.copyWith(settings: settings);
    final saved = _withChoicesOf(settings, await _store.read());
    await _store.save(isFailureOver ? saved.copyWith(lastFailedAt: () => null) : saved);
    await ref.read(automaticBackupScheduleProvider)(isOn: settings.isAutomaticBackupPossible);
  }

  Future<void> setAutomatic(bool isOn) => _saveSettings(state.settings.copyWith(isAutomatic: isOn));

  Future<void> setInterval(BackupInterval interval) =>
      _saveSettings(state.settings.copyWith(interval: interval));

  /// Shows the system folder picker. True when a folder was picked.
  Future<bool> chooseFolder() async {
    final folder = await ref
        .read(systemServiceProvider)
        .pickExportFolder(initialRelativePath: suggestedBackupFolder);
    if (folder == null) return false;
    await _saveSettings(
      state.settings.copyWith(
        folder: () => (treeUri: folder.treeUri, label: folder.label),
        lastFailedAt: () => null,
      ),
      isFailureOver: true,
    );
    await refresh();
    return true;
  }

  /// Makes a backup now; asks for a folder first when none is picked and [mayAskForFolder].
  Future<BackupNowResult> backUpNow({bool mayAskForFolder = true}) async {
    if (state.isBackingUp) return const BackupAlreadyRunning();
    if (!state.isLoaded) {
      await refresh();
      // Another call may have waited for the same reading and begun.
      if (state.isBackingUp) return const BackupAlreadyRunning();
    }
    if (state.settings.folder == null && (!mayAskForFolder || !await chooseFolder())) {
      return const BackupFolderNotPicked();
    }
    final label = state.settings.folder?.label ?? '';
    state = state.copyWith(isBackingUp: true);
    try {
      return switch (await ref.read(backupServiceProvider).backUpNow()) {
        BackupWritten(:final saved) => BackupSaved(saved.fileName, label),
        BackupSkipped(reason: BackupSkipReason.nothingToBackUp) => const BackupNothingToSave(),
        BackupSkipped(reason: BackupSkipReason.unchanged) => const BackupUnchanged(),
      };
    } on BackupFolderException {
      await ref.read(backupServiceProvider).noteBackupFailed();
      return BackupNotSaved(label);
    } on BackupFolderNotChosenException {
      return const BackupFolderNotPicked();
    } finally {
      if (ref.mounted) {
        state = state.copyWith(isBackingUp: false);
        await refresh();
      }
    }
  }

  /// The automatic backup: made when it is on, a folder is picked and one is due (the app's
  /// clock). Called when the app starts, each time it comes to the front, and by the background
  /// job while the app is closed. Null when none was due.
  Future<BackupNowResult?> backUpIfDue() async {
    final settings = await _store.read();
    if (!isAutomaticBackupDue(settings, ref.read(clockProvider)())) return null;
    return backUpNow(mayAskForFolder: false);
  }
}

final backupViewModelProvider = NotifierProvider<BackupViewModel, BackupState>(BackupViewModel.new);
