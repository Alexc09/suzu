import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/settings/ai_enabled.dart';
import '../../data/providers.dart';
import '../../data/settings/export_folder_store.dart';
import '../../data/smart_playlist_providers.dart';
import '../../data/settings/settings_providers.dart';
import 'export_sources.dart';
import 'm3u8_builder.dart';
import 'playlist_file_exporter.dart';

/// What the Export sheet was opened for, plus the two names that come from the app's wording
/// (the view model has no BuildContext).
@immutable
class ExportRequest {
  const ExportRequest({required this.selection, required this.fallbackFileName});

  final ExportSelection selection;

  /// File name used when a playlist name has only forbidden characters ("Playlist").
  final String fallbackFileName;

  @override
  bool operator ==(Object other) =>
      other is ExportRequest &&
      other.selection == selection &&
      other.fallbackFileName == fallbackFileName;

  @override
  int get hashCode => Object.hash(selection, fallbackFileName);
}

@immutable
class ExportState {
  const ExportState({
    this.isLoading = true,
    this.loadError,
    this.lists = const [],
    this.files = const [],
    this.target = ExportTarget.thisPhone,
    this.folder = ExportFolder.musicPlaylists,
    this.isWorking = false,
  });

  final bool isLoading;
  final Object? loadError;

  /// The lists that will become files (export all skips empty playlists).
  final List<ExportList> lists;

  /// One file per list, built for [target] and [folder].
  final List<PlaylistFile> files;
  final ExportTarget target;
  final ExportFolder folder;

  /// Saving or sharing is under way: the buttons are disabled.
  final bool isWorking;

  bool get isAll => lists.length != 1;

  /// One smart playlist: "Saves the 37 songs it holds now." (design `export-snapshot-note`).
  bool get isSnapshot => !isAll && lists.isNotEmpty && lists.first.isSnapshot;

  /// Export all with smart playlists in it: "Smart playlists save the songs they hold now."
  bool get hasSnapshots => isAll && lists.any((list) => list.isSnapshot);
  int get songCount => files.fold(0, (sum, file) => sum + file.songCount);
  bool get hasSongs => songCount > 0;

  /// The first list's preview lines ("What the file looks like").
  List<String> get previewLines =>
      lists.isEmpty ? const [] : previewLinesFor(lists.first.songs, target, folder);

  /// Songs of the first list not shown in the preview ("…and 43 more songs").
  int get songsAfterPreview =>
      lists.isEmpty ? 0 : max(0, lists.first.songs.length - previewSongCount);

  ExportState copyWith({
    bool? isLoading,
    Object? loadError,
    List<ExportList>? lists,
    List<PlaylistFile>? files,
    ExportTarget? target,
    ExportFolder? folder,
    bool? isWorking,
  }) => ExportState(
    isLoading: isLoading ?? this.isLoading,
    loadError: loadError ?? this.loadError,
    lists: lists ?? this.lists,
    files: files ?? this.files,
    target: target ?? this.target,
    folder: folder ?? this.folder,
    isWorking: isWorking ?? this.isWorking,
  );
}

/// The builder's `previewLines`, under another name because [ExportState] has a getter called
/// `previewLines`.
List<String> previewLinesFor(List<ExportSong> songs, ExportTarget target, ExportFolder folder) =>
    previewLines(songs, target, folder);

/// The lists of [selection], with their songs.
Future<List<ExportList>> loadExportLists(Ref ref, ExportSelection selection) => ExportSources(
  ref.read(playlistRepositoryProvider),
  ref.read(favouritesRepositoryProvider),
  ref.read(libraryRepositoryProvider),
  smartPlaylists: () => _smartPlaylists(ref),
  isAiOn: ref.read(aiEnabledProvider),
).load(selection);

/// Held while it loads, so the smart playlists are worked out even when no page shows them.
Future<List<SmartPlaylistSongs>> _smartPlaylists(Ref ref) async {
  final subscription = ref.listen(smartPlaylistSongsProvider.future, (_, _) {});
  try {
    return await subscription.read();
  } finally {
    subscription.close();
  }
}

/// What happened after Save or Share, for the snackbar.
enum ExportOutcome { done, cancelled, failed }

/// The Export sheet's logic: load the lists, build the files for the chosen target and folder,
/// then save or share them through [PlaylistFileExporter].
class ExportViewModel extends Notifier<ExportState> {
  ExportViewModel(this.request);

  final ExportRequest request;

  PlaylistFileExporter get _exporter => ref.read(playlistFileExporterProvider);
  ExportFolderStore get _folderStore => ref.read(exportFolderStoreProvider);

  @override
  ExportState build() {
    _load();
    return const ExportState();
  }

  Future<void> _load() async {
    try {
      final lists = await loadExportLists(ref, request.selection);
      final saved = await _folderStore.read();
      if (!ref.mounted) return;
      state = _withFiles(
        state.copyWith(
          isLoading: false,
          lists: lists,
          folder: saved == null ? null : _folderOf(saved),
        ),
      );
    } catch (error) {
      if (!ref.mounted) return;
      state = state.copyWith(isLoading: false, loadError: error);
    }
  }

  ExportState _withFiles(ExportState next) {
    final names = uniqueExportFileNames([
      for (final list in next.lists) list.name,
    ], fallbackName: request.fallbackFileName);
    return next.copyWith(
      files: [
        for (var i = 0; i < next.lists.length; i++)
          PlaylistFile(
            fileName: names[i],
            text: buildM3u8(next.lists[i].songs, next.target, next.folder),
            songCount: next.lists[i].songs.length,
          ),
      ],
    );
  }

  void setTarget(ExportTarget target) {
    if (target == state.target) return;
    state = _withFiles(state.copyWith(target: target));
  }

  /// "Change" next to the save folder: Android's folder picker.
  Future<ExportOutcome> changeFolder() => _attempt(() async {
    final folder = await _exporter.pickFolder(initial: state.folder);
    if (folder == null || !ref.mounted) return ExportOutcome.cancelled;
    state = _withFiles(state.copyWith(folder: folder));
    final treeUri = folder.platformUri;
    if (treeUri != null) {
      await _folderStore.save(
        SavedExportFolder(
          label: folder.label,
          treeUri: treeUri,
          storageRoot: folder.storageRoot,
          relativePath: folder.relativePath,
        ),
      );
    }
    return ExportOutcome.done;
  });

  /// Saves into the chosen folder. The default folder has no access from Android yet, so the
  /// folder picker opens first, starting there. The folder is remembered for the next export;
  /// when saving there fails (the folder was deleted, or access was taken back), it is
  /// forgotten, so the next Save asks again.
  Future<ExportOutcome> save() => _run(() async {
    if (state.folder.platformUri == null) {
      final picked = await changeFolder();
      if (picked != ExportOutcome.done) return picked;
    }
    try {
      await _exporter.saveFiles(state.folder, state.files);
    } catch (_) {
      await _folderStore.forget();
      if (ref.mounted) state = _withFiles(state.copyWith(folder: ExportFolder.musicPlaylists));
      rethrow;
    }
    return ExportOutcome.done;
  });

  Future<ExportOutcome> share() => _run(() async {
    await _exporter.shareFiles(state.files);
    return ExportOutcome.done;
  });

  /// "Share" on the snackbar after saving. The sheet (and this view model) has closed by then,
  /// so the returned function holds the files and the exporter itself.
  Future<ExportOutcome> Function() shareAfterClose() {
    final exporter = _exporter;
    final files = state.files;
    return () => _attempt(() async {
      await exporter.shareFiles(files);
      return ExportOutcome.done;
    });
  }

  Future<ExportOutcome> _run(Future<ExportOutcome> Function() action) async {
    if (state.isWorking || !state.hasSongs) return ExportOutcome.cancelled;
    state = state.copyWith(isWorking: true);
    try {
      return await _attempt(action);
    } finally {
      if (ref.mounted) state = state.copyWith(isWorking: false);
    }
  }
}

ExportFolder _folderOf(SavedExportFolder saved) => ExportFolder(
  label: saved.label,
  storageRoot: saved.storageRoot,
  relativePath: saved.relativePath,
  platformUri: saved.treeUri,
);

Future<ExportOutcome> _attempt(Future<ExportOutcome> Function() action) async {
  try {
    return await action();
  } catch (error, stack) {
    // The user sees "Couldn't save the file"; the details go to the debug log only.
    debugPrint('Export failed: $error\n$stack');
    return ExportOutcome.failed;
  }
}

final exportViewModelProvider = NotifierProvider.autoDispose
    .family<ExportViewModel, ExportState, ExportRequest>(ExportViewModel.new);
