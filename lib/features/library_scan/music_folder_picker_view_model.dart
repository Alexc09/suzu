import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';

import 'library_scan_view_model.dart';
import 'music_folder_choices.dart';
import 'music_folder_picker_state.dart';
import 'music_places.dart';
import 'not_music_folder_hints.dart';

/// The folder checklist. Page state: freed when the onboarding step or the Music folders page
/// closes.
final musicFolderPickerProvider =
    NotifierProvider.autoDispose<MusicFolderPickerViewModel, MusicFolderPickerState>(
      MusicFolderPickerViewModel.new,
    );

class MusicFolderPickerViewModel extends Notifier<MusicFolderPickerState> {
  @override
  MusicFolderPickerState build() {
    unawaited(load());
    return const MusicFolderPickerLoading();
  }

  /// Lists the folders. With nothing saved yet (first start), every folder starts ticked except
  /// those that look like audiobooks, podcasts, ringtones or voice notes. Later, every folder
  /// is ticked except those the user unticked (a new folder starts ticked).
  Future<void> load() async {
    state = const MusicFolderPickerLoading();
    try {
      final places = ref.read(musicPlacesProvider);
      final folders = await places.filter(
        await ref.read(libraryServiceProvider).listMusicFolders(),
      );
      final addedPlaces = await places.added();
      final removedDefaults = await places.removedDefaults();
      final chosen = await ref.read(musicFolderChoicesProvider).tickedPaths(folders);
      final isFirstStart = chosen == null;
      final saved = chosen ?? const <String>{};
      final hints = isFirstStart
          ? await ref.read(notMusicFolderHintsProvider.future)
          : NotMusicFolderHints.none;
      if (!ref.mounted) return;
      final notMusicKinds = {
        for (final folder in folders) folder.path: ?hints.matchIn(folder.relativePath),
      };
      final listed = {for (final folder in folders) folder.path};
      state = MusicFolderPickerLoaded(
        folders: folders,
        tickedPaths: isFirstStart ? listed.difference(notMusicKinds.keys.toSet()) : saved,
        savedPaths: saved,
        notMusicKinds: notMusicKinds,
        addedPlaces: addedPlaces,
        removedDefaults: removedDefaults,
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
    state = current.copyWith(tickedPaths: {for (final f in current.folders) f.path});
  }

  /// The ticked folders in [place], for [restoreTicks]. Null while no list shows.
  Set<String>? ticksIn(String place) => switch (state) {
    final MusicFolderPickerLoaded loaded => {
      for (final folder in loaded.foldersInPlace(place))
        if (loaded.tickedPaths.contains(folder.path)) folder.path,
    },
    _ => null,
  };

  /// [place] came back with Undo: its folders are ticked as they were.
  void restoreTicks(String place, Set<String> ticked) {
    final current = state;
    if (current is! MusicFolderPickerLoaded) return;
    final inPlace = {for (final folder in current.foldersInPlace(place)) folder.path};
    state = current.copyWith(
      tickedPaths: {...current.tickedPaths.difference(inPlace), ...ticked.intersection(inPlace)},
    );
  }

  /// The places changed (all the lists are as they are now). The ticks the user set
  /// stay; a folder that is new starts ticked. With [isRescanned] the new folders also count as
  /// saved (the scan that follows takes them), so the page shows no change waiting for a rescan.
  /// Those in [untickedPaths] start unticked: folders that came back.
  void showPlaces({
    required List<MusicFolder> folders,
    required List<String> addedPlaces,
    required List<String> removedDefaults,
    required bool isRescanned,
    Set<String> untickedPaths = const {},
  }) {
    final current = state;
    if (current is! MusicFolderPickerLoaded) {
      unawaited(load());
      return;
    }
    final listed = {for (final folder in folders) folder.path};
    final earlier = {for (final folder in current.folders) folder.path};
    final fresh = listed.difference(earlier).difference(untickedPaths);
    state = current.copyWith(
      folders: folders,
      tickedPaths: {...current.tickedPaths.intersection(listed), ...fresh},
      savedPaths: {...current.savedPaths.intersection(listed), if (isRescanned) ...fresh},
      addedPlaces: addedPlaces,
      removedDefaults: removedDefaults,
    );
  }

  /// Saves the ticked folders and starts a scan with them (not awaited: the scan reports its
  /// own progress through [libraryScanProvider]).
  Future<void> saveAndScan() async {
    final current = _loaded;
    final scans = ref.read(libraryScanProvider.notifier);
    await ref.read(musicFolderChoicesProvider).save(current.folders, current.tickedPaths);
    if (ref.mounted) state = current.copyWith(savedPaths: current.tickedPaths);
    unawaited(scans.scanAfterChange());
  }

  MusicFolderPickerLoaded get _loaded => switch (state) {
    final MusicFolderPickerLoaded loaded => loaded,
    _ => throw StateError('The folder list is not loaded yet'),
  };
}
