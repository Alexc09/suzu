import 'dart:math';

import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/data/backup/placed_songs.dart';
import 'package:music_player/data/backup/restore_library.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/platform/music_folder_rules.dart';
import 'package:music_player/platform/providers.dart';

import 'library_scan_state.dart';
import 'library_scan_view_model.dart';
import 'music_folder_choices.dart';
import 'music_places.dart';

/// [RestoreLibrary] with the user's places, ticks and scan. Every call reads its providers anew: a
/// restore of the settings replaces them.
class ScanningRestoreLibrary implements RestoreLibrary {
  ScanningRestoreLibrary(this._ref);

  final Ref _ref;

  MusicPlaces get _places => _ref.read(musicPlacesProvider);
  MusicFolderChoices get _choices => _ref.read(musicFolderChoicesProvider);

  @override
  Future<RestoredFolders> switchOn({
    required Set<String> ofNewSongs,
    required Set<String> ofSongsHere,
  }) async {
    final listed = await _ref.read(libraryServiceProvider).listMusicFolders();
    final listedPaths = {for (final folder in listed) folder.path};
    final places = await _places.all();
    final removedDefaults = await _places.removedDefaults();
    // First of all, with the places as they are: it takes over a choice that an older version saved.
    final tickedNow = await _choices.tickedPaths(await _places.filter(listed));
    if (tickedNow != null && await _ref.read(untickedFoldersStoreProvider).read() == null) {
      // Such a choice, and Android lists none of its folders yet: a save now would forget it.
      return (switchedOn: const <String, bool>{}, keptOff: const <String>{});
    }
    final unticked = await _choices.untickedPaths() ?? const <String>{};

    final keptOff = <String>{};
    final switchedOn = <String, bool>{};
    final outside = <({String path, String relativePath, bool wasOff})>[];
    for (final path in {...ofNewSongs, ...ofSongsHere}) {
      final relativePath = songPlaceOf('$path/')?.relativePath ?? '';
      final isInPlaces = isInMusicPlaces(relativePath, places);
      final isUnticked = unticked.contains(path);
      final wasOff = isUnticked || (!isInPlaces && isInMusicPlaces(relativePath, removedDefaults));
      if (wasOff && !ofNewSongs.contains(path)) {
        keptOff.add(path);
      } else if (!isInPlaces && relativePath.isNotEmpty) {
        outside.add((path: path, relativePath: relativePath, wasOff: wasOff));
      } else if (isUnticked && listedPaths.contains(path)) {
        switchedOn[path] = true;
      }
    }

    final newPlaces = <String>[];
    for (final group in groupBy(
      outside,
      (folder) => topFolderOf(folder.relativePath)!.toLowerCase(),
    ).values) {
      if (!group.any((folder) => listedPaths.contains(folder.path))) continue;
      // One place for all of them: one for each album would make a list nobody can read.
      newPlaces.add(_commonFolder([for (final folder in group) folder.relativePath]));
      for (final folder in group) {
        // An unticked folder can only be ticked once it is listed.
        if (unticked.contains(folder.path) && !listedPaths.contains(folder.path)) continue;
        switchedOn[folder.path] = folder.wasOff;
      }
    }

    if (switchedOn.isNotEmpty || (tickedNow == null && listed.isNotEmpty)) {
      final listedThen = [
        for (final folder in listed)
          if (isInMusicPlaces(folder.relativePath, [...places, ...newPlaces])) folder,
      ];
      // Without a choice yet, all folders of the places are on.
      final ticked =
          tickedNow ??
          {
            for (final folder in listedThen)
              if (isInMusicPlaces(folder.relativePath, places)) folder.path,
          };
      // The ticks before the places: when the app ends in between, the other folders that come in with
      // a new place are off already.
      await _choices.save(listedThen, {...ticked, ...switchedOn.keys});
      for (final place in newPlaces) {
        await _places.add(place);
      }
      _ref.invalidate(looksOnlyInMusicAndDownloadProvider);
    }
    return (switchedOn: switchedOn, keptOff: keptOff);
  }

  /// The deepest folder that holds all [relativePaths], which have the same top folder.
  static String _commonFolder(List<String> relativePaths) {
    var common = _partsOf(relativePaths.first);
    for (final path in relativePaths.skip(1)) {
      final parts = _partsOf(path);
      var same = 0;
      while (same < min(common.length, parts.length) &&
          common[same].toLowerCase() == parts[same].toLowerCase()) {
        same++;
      }
      common = common.sublist(0, same);
    }
    return normalisePlacePath(common.join('/'));
  }

  static List<String> _partsOf(String relativePath) =>
      normalisePlacePath(relativePath).split('/')..removeLast();

  @override
  Future<RestoreScan> scan() async {
    final scans = _ref.read(libraryScanProvider.notifier);
    await scans.scanAfterChange();
    // Something else asked for the next scan at once: its result counts.
    if (_ref.read(libraryScanProvider) is LibraryScanRunning) await scans.scan();
    return switch (_ref.read(libraryScanProvider)) {
      LibraryScanFinished() => RestoreScan.done,
      LibraryScanAccessLost() => RestoreScan.noMusicAccess,
      LibraryScanIdle() || LibraryScanRunning() || LibraryScanFailed() => RestoreScan.failed,
    };
  }
}
