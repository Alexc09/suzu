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

  /// Shows Android's folder picker and adds the picked folder as a place to look for music.
  /// With [rescan] (Settings) the library is scanned again at once; at the first start the
  /// first scan follows later.
  Future<PlacePick> pickPlace({required bool rescan}) async {
    final String? picked;
    try {
      picked = await ref.read(libraryServiceProvider).pickMusicPlace();
    } on MusicPlaceNotSupportedException {
      return const PlacePick(PlacePickOutcome.notSupported);
    }
    if (picked == null) return const PlacePick(PlacePickOutcome.cancelled);
    if (!await addPlace(picked, rescan: rescan)) {
      return PlacePick(PlacePickOutcome.alreadyListed, place: picked);
    }
    return PlacePick(
      PlacePickOutcome.added,
      place: picked,
      songCount: _loaded.songsInPlace(picked),
    );
  }

  /// Adds [place] (`Podcasts/`). False when it is already a place or inside one.
  Future<bool> addPlace(String place, {required bool rescan}) async {
    final isNew = await ref.read(musicPlacesProvider).add(place);
    if (isNew) await _refreshFolders(rescan: rescan);
    return isNew;
  }

  /// Stops looking in [place]; its folders leave the checklist.
  Future<void> removePlace(String place, {required bool rescan}) async {
    await ref.read(musicPlacesProvider).remove(place);
    await _refreshFolders(rescan: rescan);
  }

  /// Lists the folders again after the places changed. The ticks the user set stay; a folder
  /// that is new starts ticked. With [rescan] the new folders also count as saved (the scan that
  /// follows takes them), so the page shows no change waiting for a rescan.
  Future<void> _refreshFolders({required bool rescan}) async {
    final current = _loaded;
    final places = ref.read(musicPlacesProvider);
    final folders = await places.filter(await ref.read(libraryServiceProvider).listMusicFolders());
    final addedPlaces = await places.added();
    if (!ref.mounted) return;
    final listed = {for (final folder in folders) folder.path};
    final earlier = {for (final folder in current.folders) folder.path};
    final fresh = listed.difference(earlier);
    state = current.copyWith(
      folders: folders,
      tickedPaths: {...current.tickedPaths.intersection(listed), ...fresh},
      savedPaths: {...current.savedPaths.intersection(listed), if (rescan) ...fresh},
      addedPlaces: addedPlaces,
    );
    if (rescan) unawaited(ref.read(libraryScanProvider.notifier).scan());
  }

  /// Saves the ticked folders and starts a scan with them (not awaited: the scan reports its
  /// own progress through [libraryScanProvider]).
  Future<void> saveAndScan() async {
    final current = _loaded;
    await ref.read(musicFolderChoicesProvider).save(current.folders, current.tickedPaths);
    if (ref.mounted) state = current.copyWith(savedPaths: current.tickedPaths);
    unawaited(ref.read(libraryScanProvider.notifier).scan());
  }

  MusicFolderPickerLoaded get _loaded => switch (state) {
    final MusicFolderPickerLoaded loaded => loaded,
    _ => throw StateError('The folder list is not loaded yet'),
  };
}

enum PlacePickOutcome { cancelled, notSupported, alreadyListed, added }

/// What "Add a folder" did: [place] is the picked folder (`Podcasts/`) and [songCount] the songs
/// found in it (only for [PlacePickOutcome.added]).
class PlacePick {
  const PlacePick(this.outcome, {this.place, this.songCount = 0});

  final PlacePickOutcome outcome;
  final String? place;
  final int songCount;
}
