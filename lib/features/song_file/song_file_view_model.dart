import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/song_file/song_file_seam.dart';
import '../../platform/models.dart';
import '../../platform/providers.dart';
import '../../platform/song_file_service.dart';
import 'song_file_name.dart';
import 'song_file_state.dart';

/// What the last save was asked for. The sheet can be closed while it runs; opened again, it
/// needs this for Try again and for the folder's name.
typedef _LastSave = ({
  int songId,
  String name,
  bool isNameTyped,
  ExportFolder? folder,
  bool withEqualizer,
});

class _LastSaveNotifier extends Notifier<_LastSave?> {
  @override
  _LastSave? build() => null;

  void remember(_LastSave save) => state = save;
}

final _lastSaveProvider = NotifierProvider<_LastSaveNotifier, _LastSave?>(_LastSaveNotifier.new);

/// The sheet "Save as a song file". Closing it does not stop a save that runs; opened again for
/// the same song, it shows that save.
class SongFileViewModel extends Notifier<SongFileState> {
  SongFileViewModel(this.source);

  final SongFileSource source;

  SongFileService get _files => ref.read(songFileServiceProvider);

  /// Counts the folders that were opened, so that a late answer for an earlier one is dropped.
  int _folderTurn = 0;

  /// The folder being looked at; done when size, room and names are known.
  Future<void> _folderOpened = Future.value();

  /// From Save until the service has the save.
  bool _isStarting = false;

  /// Cancel was tapped. Steps of that save that still come in are dropped.
  bool _isCancelled = false;

  /// The file is whole, and the library is looking for it. Too late for Cancel.
  bool _isFindingFile = false;

  /// A status that came in is newer than the answer to [SongFileService.status].
  bool _heardStatus = false;

  /// The save on screen was started by this app run, so Try again knows what to do.
  bool _isSaveKnown = false;

  @override
  SongFileState build() {
    final files = ref.watch(songFileServiceProvider);
    final statuses = files.statuses.listen(
      _onStatus,
      onError: (Object error, StackTrace stack) =>
          debugPrint('Song file status failed: $error\n$stack'),
    );
    ref.onDispose(statuses.cancel);
    ref.onDispose(() => unawaited(_tellClosed(files)));
    final start = SongFileState(source: source, name: '');
    _folderOpened = _begin();
    return start.copyWith(name: start.nameRules.startName(source.title));
  }

  /// Shows a save that runs already, then looks at the folder.
  Future<void> _begin() async {
    final running = await _runningSave();
    if (!ref.mounted) return;
    if (running != null && !_heardStatus) _onStatus(running);
    if (state.phase is SongFileSaving) _recallLastSave(running);
    // The user picked a folder in the meantime.
    if (_folderTurn > 0) return;
    await _lookInto(state.folder);
  }

  Future<SongFileStatus?> _runningSave() async {
    try {
      final status = await _files.status();
      return status != null && status.isRunning ? status : null;
    } catch (error, stack) {
      debugPrint('Song file status could not be read: $error\n$stack');
      return null;
    }
  }

  /// The sheet is gone, so nobody tries a failed save again. A save that runs goes on.
  static Future<void> _tellClosed(SongFileService files) async {
    try {
      await files.closed();
    } catch (error, stack) {
      debugPrint('Song file could not be put away: $error\n$stack');
    }
  }

  void _recallLastSave(SongFileStatus? running) {
    final last = ref.read(_lastSaveProvider);
    if (last == null || last.songId != source.songId) return _recallFrom(running);
    _isSaveKnown = true;
    state = state.copyWith(
      name: last.name,
      isNameTyped: last.isNameTyped,
      folder: () => last.folder,
      withEqualizer: last.withEqualizer && state.canAddEqualizer,
    );
  }

  /// A save from before the app was opened again says itself what it was asked for.
  void _recallFrom(SongFileStatus? running) {
    if (running == null || running.songId != source.songId) return;
    final ending = running.fileName.lastIndexOf('.');
    _isSaveKnown = true;
    state = state.copyWith(
      name: ending < 0 ? running.fileName : running.fileName.substring(0, ending),
      isNameTyped: true,
      folder: () => running.folder,
      withEqualizer: running.hasEqualizer && state.canAddEqualizer,
    );
  }

  // The form.

  void typeName(String typed) {
    final name = SongFileNameRules.onOneLine(typed);
    if (state.phase is! SongFileForm || name == state.name) return;
    state = state.copyWith(
      name: name,
      // Typed back to what the app filled in, it follows the folder again.
      isNameTyped: name != _startName(state),
      showsEmptyName: false,
    );
  }

  /// "Use “… (Edited 2)”" under a name that is taken.
  void useFreeName() {
    if (state.nameProblem case SongFileNameTaken(:final freeName)) typeName(freeName);
  }

  void setWithEqualizer(bool value) {
    if (state.phase is! SongFileForm || !state.canAddEqualizer) return;
    state = state.copyWith(withEqualizer: value);
  }

  /// Opens the phone's folder picker in the folder chosen now. True when the user picked one.
  Future<bool> pickFolder() async {
    if (state.phase is! SongFileForm) return false;
    final ExportFolder? picked;
    try {
      picked = await ref
          .read(systemServiceProvider)
          .pickExportFolder(
            initialRelativePath: state.folder == null
                ? songFileStartFolder
                : state.folder!.relativePath,
          );
    } catch (error, stack) {
      debugPrint('Folder picker failed: $error\n$stack');
      return false;
    }
    if (!ref.mounted || picked == null || state.phase is! SongFileForm) return false;
    unawaited(_openFolder(picked));
    return true;
  }

  Future<void> _openFolder(ExportFolder? folder) => _folderOpened = _lookInto(folder);

  /// Size, room and names of [folder]. A name the app filled in follows them.
  Future<void> _lookInto(ExportFolder? folder) async {
    final turn = ++_folderTurn;
    bool isLeft() => !ref.mounted || turn != _folderTurn;
    state = state.copyWith(
      folder: () => folder,
      plan: () => null,
      taken: const TakenFileNames.none(),
    );
    try {
      final plan = await _files.plan(source.mediaStoreId, treeUri: folder?.treeUri);
      if (isLeft()) return;
      final hasFolder = plan.problem != SongFileProblem.folderUnavailable;
      if (!hasFolder && folder != null) {
        throw const SongFileException(SongFileProblem.folderUnavailable);
      }
      final names = hasFolder ? await _files.namesIn(treeUri: folder?.treeUri) : const <String>[];
      if (isLeft()) return;
      final opened = state.copyWith(
        plan: () => plan,
        extension: plan.extension,
        taken: TakenFileNames(names),
      );
      state = opened.isNameTyped ? opened : opened.copyWith(name: _startName(opened));
    } catch (error, stack) {
      debugPrint('Song file folder could not be read: $error\n$stack');
      // A save that runs says itself how it ends.
      if (isLeft() || (state.phase is SongFileSaving && !_isStarting)) return;
      _fail(_problemOf(error), fileName: state.fileName);
    }
  }

  String _startName(SongFileState of) => of.nameRules.startName(source.title);

  // Saving.

  /// Checks the name and the room, then starts the save. Does nothing while another song is
  /// being saved.
  Future<void> save() async {
    if (state.phase is! SongFileForm || _isStarting) return;
    _isStarting = true;
    try {
      await _latestFolder();
      if (!ref.mounted || state.phase is! SongFileForm) return;
      // The folder could not be read while an earlier save ran.
      if (state.plan == null) await _openFolder(state.folder);
      if (!ref.mounted) return;
      if (state.needsFolder) {
        if (!await pickFolder() || !ref.mounted) return;
        await _latestFolder();
      }
      if (!ref.mounted || state.phase is! SongFileForm) return;
      await _checkAndStart();
    } finally {
      _isStarting = false;
    }
  }

  /// After "Couldn’t save" or "Not enough room": looks at the folder again, and saves.
  Future<void> tryAgain() async {
    final failed = state.phase;
    if (failed is! SongFileFailed || _isStarting) return;
    if (!failed.triesAgainAtOnce) {
      state = state.copyWith(phase: const SongFileForm());
      return _openFolder(state.folder);
    }
    _isStarting = true;
    _isCancelled = false;
    state = state.copyWith(phase: SongFileSaving(fileName: state.fileName, percent: 0));
    try {
      await _openFolder(state.folder);
      if (!ref.mounted || state.phase is! SongFileSaving) return;
      if (_isCancelled) return _backToForm();
      await _checkAndStart();
    } finally {
      _isStarting = false;
    }
  }

  /// Waits for the folder, also when another one is picked while waiting.
  Future<void> _latestFolder() async {
    Future<void> waitedFor;
    do {
      waitedFor = _folderOpened;
      await waitedFor;
    } while (!identical(waitedFor, _folderOpened));
  }

  Future<void> _checkAndStart() async {
    if (state.otherSave != null) return _backToForm();
    if (state.nameProblem != null) {
      state = state.copyWith(phase: const SongFileForm(), showsEmptyName: true);
      return;
    }
    final fileName = state.fileName;
    final plan = state.plan!;
    final problem = plan.problem ?? (plan.hasRoom ? null : SongFileProblem.noSpace);
    _isSaveKnown = true;
    if (problem != null) return _fail(problem, fileName: fileName);

    final name = SongFileNameRules.tidy(state.name);
    _isCancelled = false;
    ref.read(_lastSaveProvider.notifier).remember((
      songId: source.songId,
      name: name,
      isNameTyped: state.isNameTyped,
      folder: state.folder,
      withEqualizer: state.withEqualizer,
    ));
    state = state.copyWith(phase: SongFileSaving(fileName: fileName, percent: 0));
    final files = _files;
    try {
      final isStarted = await files.start(
        SongFileRequest(
          mediaStoreId: source.mediaStoreId,
          songId: source.songId,
          title: name,
          nameWithoutExtension: name,
          treeUri: state.folder?.treeUri,
          withEqualizer: state.withEqualizer,
        ),
      );
      if (!isStarted) return await _showOtherSave();
      if (_isCancelled) await _stop(files);
    } catch (error, stack) {
      debugPrint('Song file could not be started: $error\n$stack');
      if (ref.mounted) _fail(_problemOf(error), fileName: fileName);
    }
  }

  /// Another save was started that this sheet did not know of.
  Future<void> _showOtherSave() async {
    if (!ref.mounted) return;
    _backToForm();
    _heardStatus = false;
    final running = await _runningSave();
    if (ref.mounted && running != null && !_heardStatus) _onStatus(running);
  }

  /// Stops the save and goes back to the form. A save that is done first stays saved.
  Future<void> cancel() async {
    if (state.phase is! SongFileSaving || _isCancelled || _isFindingFile) return;
    _isCancelled = true;
    // Whoever starts it now stops it as soon as it can be stopped.
    if (!_isStarting) await _stop(_files);
  }

  Future<void> _stop(SongFileService files) async {
    try {
      await files.cancel();
    } catch (error, stack) {
      debugPrint('Song file could not be cancelled: $error\n$stack');
      _isCancelled = false;
      return;
    }
    if (ref.mounted && state.phase is SongFileSaving) _backToForm();
  }

  void _backToForm() => state = state.copyWith(phase: const SongFileForm());

  void _onStatus(SongFileStatus status) {
    if (!ref.mounted) return;
    _heardStatus = true;
    if (status.songId != source.songId) {
      state = state.copyWith(otherSave: () => status.isRunning ? status : null);
      return;
    }
    if (status.isRunning) {
      if (_isCancelled) return;
      state = state.copyWith(
        phase: SongFileSaving(fileName: status.fileName, percent: status.percent),
      );
    } else if (state.phase is SongFileSaving && !_isFindingFile) {
      unawaited(_end(status));
    }
  }

  Future<void> _end(SongFileStatus status) async {
    if (status.isSaved) {
      if (ref.read(findSavedSongFileProvider) case final find?) {
        await _findFile(find);
        if (!ref.mounted) return;
      }
      state = state.copyWith(
        phase: SongFileSaved(
          fileName: status.fileName,
          bytes: status.savedBytes!,
          mediaStoreId: status.savedMediaStoreId,
          isFolderKnown: _isSaveKnown,
          hasEqualizer: status.hasEqualizer,
        ),
      );
    } else if (status.problem case final problem?) {
      _fail(problem, fileName: status.fileName);
    } else {
      _backToForm();
    }
  }

  /// Before "It’s in your library now" is said.
  Future<void> _findFile(Future<void> Function() find) async {
    _isFindingFile = true;
    try {
      await find();
    } catch (error, stack) {
      debugPrint('The new song file could not be looked for: $error\n$stack');
    } finally {
      _isFindingFile = false;
    }
  }

  void _fail(SongFileProblem problem, {required String fileName}) {
    if (problem == SongFileProblem.nameTaken) {
      // Android can know of a file that the list of the folder left out.
      state = state.copyWith(phase: const SongFileForm(), taken: state.taken.plus(fileName));
      return;
    }
    final isFolderGone = problem == SongFileProblem.folderUnavailable;
    state = state.copyWith(
      phase: SongFileFailed(
        fileName: fileName,
        problem: problem,
        triesAgainAtOnce: _isSaveKnown && !isFolderGone && problem != SongFileProblem.tooLarge,
      ),
    );
    if (isFolderGone && state.folder != null) unawaited(_openFolder(null));
  }

  static SongFileProblem _problemOf(Object error) =>
      error is SongFileException ? error.problem : SongFileProblem.writeFailed;
}

final songFileViewModelProvider = NotifierProvider.autoDispose
    .family<SongFileViewModel, SongFileState, SongFileSource>(SongFileViewModel.new);
