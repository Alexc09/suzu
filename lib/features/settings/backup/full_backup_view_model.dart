import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/backup/full_backup_service.dart';
import '../../../data/settings/backup_settings_store.dart';
import '../../../data/settings/settings_providers.dart';
import '../../../platform/full_backup_service.dart';
import 'backup_wiring.dart';

/// Backups with all songs, on the Backup page: the switch, the running backup and its end.
@immutable
class FullBackupViewState {
  const FullBackupViewState({
    this.isChosen = false,
    this.songs,
    this.isStarting = false,
    this.isStopping = false,
    this.job,
    this.givenBackCount = 0,
  });

  /// "Include your songs" as saved.
  final bool isChosen;

  /// All songs of the library; null until counted.
  final ({int count, int bytes})? songs;

  /// The usual backup file is being made, before the songs.
  final bool isStarting;
  final bool isStopping;

  /// The running backup, or an end that the user has not seen.
  final FullBackupState? job;

  /// Goes up when an end has to be told after all ([FullBackupViewModel.giveBack]).
  final int givenBackCount;

  /// The switch shows. Never where the platform can't make these backups: [songs] stays null there.
  bool get isOffered => (songs?.count ?? 0) > 0;

  bool get isOn => isOffered && isChosen;

  bool get isBusy => isStarting || job is FullBackupRunning;

  FullBackupEnd? get end => switch (job) {
    final FullBackupEnd end => end,
    _ => null,
  };

  /// A card about [job] takes the place of the status card.
  bool get hasCard => switch (job) {
    null || FullBackupSaved() || FullBackupStopped() => false,
    FullBackupRunning(:final isPreparing) => !isPreparing,
    _ => true,
  };

  FullBackupViewState copyWith({
    bool? isChosen,
    ({int count, int bytes})? songs,
    bool? isStarting,
    bool? isStopping,
    FullBackupState? Function()? job,
    int? givenBackCount,
  }) => FullBackupViewState(
    isChosen: isChosen ?? this.isChosen,
    songs: songs ?? this.songs,
    isStarting: isStarting ?? this.isStarting,
    isStopping: isStopping ?? this.isStopping,
    job: job == null ? this.job : job(),
    givenBackCount: givenBackCount ?? this.givenBackCount,
  );
}

/// Whether a message is all there is to tell. The other ends have a card or a sheet on the Backup page.
bool isToldByMessage(FullBackupEnd end) => switch (end) {
  FullBackupSaved(:final leftOut) => leftOut.isEmpty,
  FullBackupStopped() => true,
  _ => false,
};

/// Where the Backup page is, which tells the ends itself while it shows.
enum BackupPagePlace { closed, covered, onShow }

/// Lives as long as the app, so a backup and its end are known on every page.
class FullBackupViewModel extends Notifier<FullBackupViewState> {
  int _changeCount = 0;

  /// The last end that a message told.
  FullBackupEnd? _toldEnd;

  /// Set by the Backup page.
  BackupPagePlace pagePlace = BackupPagePlace.closed;

  FullBackups get _backups => ref.read(fullBackupsProvider);
  BackupSettingsStore get _store => ref.read(backupSettingsStoreProvider);

  @override
  FullBackupViewState build() {
    final backups = ref.watch(fullBackupsProvider);
    if (backups.isAvailable) {
      final states = backups.states.listen(
        _show,
        onError: (Object error) => debugPrint('The state of the full backup is unknown: $error'),
      );
      ref.onDispose(states.cancel);
    }
    return const FullBackupViewState();
  }

  void _show(FullBackupState? job) {
    // An end follows a running backup, so this is the same one told twice.
    if (job is FullBackupEnd && job.runtimeType == state.job.runtimeType) return;
    state = state.copyWith(job: () => job, isStopping: job is FullBackupRunning ? null : false);
  }

  /// Reads the switch and the size of the library.
  Future<void> refresh() async {
    if (!_backups.isAvailable) return;
    final changesBefore = _changeCount;
    final isChosen = await _store.readIncludesSongs();
    final songs = await _backups.songsSize();
    if (!ref.mounted) return;
    state = state.copyWith(isChosen: _changeCount == changesBefore ? isChosen : null, songs: songs);
  }

  /// Whether "Back up now" takes the songs along.
  Future<bool> isWanted() async {
    if (state.songs == null) await refresh();
    return state.isOn;
  }

  /// Goes back, and throws, when it can't be saved.
  Future<bool> choose({required bool includesSongs}) async {
    final before = state.isChosen;
    final change = ++_changeCount;
    state = state.copyWith(isChosen: includesSongs);
    try {
      await _store.saveIncludesSongs(includesSongs);
      return true;
    } on Exception {
      if (ref.mounted && change == _changeCount) state = state.copyWith(isChosen: before);
      rethrow;
    }
  }

  /// Needs a picked folder. A start that fails shows as [FullBackupFailed].
  Future<FullBackupStart?> start() async {
    if (state.isBusy) return FullBackupStart.alreadyRunning;
    state = state.copyWith(isStarting: true);
    try {
      return await _backups.start();
    } on Exception catch (error) {
      debugPrint('Could not start the full backup: $error');
      if (ref.mounted) state = state.copyWith(job: () => const FullBackupFailed(folder: null));
      return null;
    } finally {
      if (ref.mounted) state = state.copyWith(isStarting: false);
    }
  }

  Future<void> stop() async {
    if (state.isStopping || state.job is! FullBackupRunning) return;
    state = state.copyWith(isStopping: true);
    try {
      await _backups.stop();
    } on Exception catch (error) {
      debugPrint('Could not stop the full backup: $error');
      if (ref.mounted) state = state.copyWith(isStopping: false);
    }
  }

  Future<Map<String, String>> artistsOf(List<FullBackupLeftOut> songs) => _backups.artistsOf(songs);

  bool wasTold(FullBackupEnd end) => identical(end, _toldEnd);

  /// True for the first caller, which then shows the message about [end].
  bool claimMessage(FullBackupEnd end) {
    if (wasTold(end)) return false;
    _toldEnd = end;
    return true;
  }

  /// The caller of [claimMessage] could not tell all of [end] after all; the next page does it.
  void giveBack(FullBackupEnd end) {
    if (!ref.mounted || !wasTold(end) || !identical(state.job, end)) return;
    _toldEnd = null;
    state = state.copyWith(givenBackCount: state.givenBackCount + 1);
  }

  /// The user has seen [end]. A newer one stays.
  Future<void> forget(FullBackupEnd end) async {
    if (!ref.mounted || !identical(state.job, end)) return;
    state = state.copyWith(job: () => null);
    try {
      await _backups.forgetEnd();
    } on Exception catch (error) {
      // Told again at the next start.
      debugPrint('Could not forget the end of the full backup: $error');
    }
  }
}

final fullBackupViewModelProvider = NotifierProvider<FullBackupViewModel, FullBackupViewState>(
  FullBackupViewModel.new,
);
