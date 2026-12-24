import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../platform/models.dart';
import '../../platform/music_folder_rules.dart';
import 'music_folder_choices.dart';
import 'music_places.dart';

/// Android's id for the phone's own storage; an SD card has another one.
const String phoneStorageRoot = 'primary';

/// How Android's folder picker can name the Documents folder of the phone.
const String _documentsRoot = 'home';
const String _documentsFolder = 'Documents/';

/// `/storage/emulated/0/Music/Live` or, on an SD card, `/storage/1A2B-3C4D/Music/Live`.
final RegExp _absoluteFolder = RegExp(r'^/storage/(?:emulated/\d+|([^/]+))/(.+)$');

final libraryFolderCheckProvider = Provider<LibraryFolderCheck>(
  (ref) =>
      LibraryFolderCheck(ref.watch(musicPlacesProvider), ref.watch(musicFolderChoicesProvider)),
);

/// Whether the library shows the songs of a folder that the user picked for a new file. The rules
/// are those of `LibraryScanService`: the folder is in a place to look for music, on any volume,
/// and the user did not untick it. A folder the library does not know yet counts as ticked, and an
/// unticked folder says nothing about its subfolders.
///
/// On Android 9 and older the scan finds no songs in Music or Download of an SD card. The app does
/// not know the Android version here, so it says yes for them.
class LibraryFolderCheck {
  LibraryFolderCheck(this._places, this._choices);

  final MusicPlaces _places;
  final MusicFolderChoices _choices;

  /// The answer for any folder, with the places and ticks of now.
  Future<bool Function(ExportFolder folder)> read() async {
    final places = await _places.all();
    final untickedPaths = await _choices.untickedPaths();
    if (untickedPaths == null) return (_) => false;
    final unticked = {for (final path in untickedPaths) ?_ofPath(path)};
    return (folder) {
      final picked = _ofPicked(folder);
      return picked != null &&
          isInMusicPlaces(picked.relativePath, places) &&
          !unticked.contains(picked);
    };
  }

  static _VolumeFolder? _ofPath(String path) => switch (_absoluteFolder.firstMatch(path)) {
    null => null,
    final match => _volumeFolder(match[1] ?? phoneStorageRoot, match[2]!),
  };

  /// Null for a place without a path (a cloud drive).
  static _VolumeFolder? _ofPicked(ExportFolder folder) => switch (folder) {
    ExportFolder(storageRoot: _documentsRoot, :final relativePath?) => _volumeFolder(
      phoneStorageRoot,
      '$_documentsFolder$relativePath',
    ),
    ExportFolder(:final storageRoot?, :final relativePath?) => _volumeFolder(
      storageRoot,
      relativePath,
    ),
    _ => null,
  };

  /// In one spelling, because neither Android's storage nor the places tell capitals apart.
  static _VolumeFolder _volumeFolder(String volume, String relativePath) =>
      (volume: volume.toLowerCase(), relativePath: normalisePlacePath(relativePath).toLowerCase());
}

typedef _VolumeFolder = ({String volume, String relativePath});
