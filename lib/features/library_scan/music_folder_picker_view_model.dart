import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';

import 'library_scan_view_model.dart';
import 'music_folder_picker_state.dart';

/// The folder checklist. Page state: freed when the onboarding step or the Music folders page
/// closes.
final musicFolderPickerProvider =
    NotifierProvider.autoDispose<
      MusicFolderPickerViewModel,
      MusicFolderPickerState
    >(MusicFolderPickerViewModel.new);

class MusicFolderPickerViewModel extends Notifier<MusicFolderPickerState> {
  @override
  MusicFolderPickerState build() {
    unawaited(load());
    return const MusicFolderPickerLoading();
  }

  /// Lists the folders. With nothing saved yet (first start), every folder starts ticked.
  Future<void> load() async {
    state = const MusicFolderPickerLoading();
    try {
      final folders = await ref.read(libraryServiceProvider).listMusicFolders();
      final saved = {
        for (final folder
            in await ref.read(libraryRepositoryProvider).pickedFolders())
          folder.path,
      };
      if (!ref.mounted) return;
      final listed = {for (final folder in folders) folder.path};
      state = MusicFolderPickerLoaded(
        folders: folders,
        tickedPaths: saved.isEmpty ? listed : saved.intersection(listed),
        savedPaths: saved,
      );
    } on AudioPermissionDeniedException {
      if (ref.mounted) state = const MusicFolderPickerAccessLost();
    } catch (error) {
      if (ref.mounted) state = MusicFolderPickerFailed(error);
    }
  }

  void toggle(String folderPath) {
    final current = _loaded;
    final ticked = {...current.tickedPaths};
    if (!ticked.remove(folderPath)) ticked.add(folderPath);
    state = current.copyWith(tickedPaths: ticked);
  }

  void tickAll() {
    final current = _loaded;
    state = current.copyWith(
      tickedPaths: {for (final f in current.folders) f.path},
    );
  }

  /// Saves the ticked folders and starts a scan with them (not awaited: the scan reports its
  /// own progress through [libraryScanProvider]).
  Future<void> saveAndScan() async {
    final current = _loaded;
    await ref.read(libraryRepositoryProvider).setPickedFolders([
      for (final folder in current.folders)
        if (current.tickedPaths.contains(folder.path))
          PickedFolder(path: folder.path, relativePath: folder.relativePath),
    ]);
    if (ref.mounted) state = current.copyWith(savedPaths: current.tickedPaths);
    unawaited(ref.read(libraryScanProvider.notifier).scan());
  }

  MusicFolderPickerLoaded get _loaded => switch (state) {
    final MusicFolderPickerLoaded loaded => loaded,
    _ => throw StateError('The folder list is not loaded yet'),
  };
}
