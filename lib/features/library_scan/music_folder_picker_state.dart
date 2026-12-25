import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/music_folder_rules.dart';

/// The folder checklist (onboarding step and Settings › Music folders).
@immutable
sealed class MusicFolderPickerState {
  const MusicFolderPickerState();
}

class MusicFolderPickerLoading extends MusicFolderPickerState {
  const MusicFolderPickerLoading();
}

/// Music access is off, so the folders can't be listed.
class MusicFolderPickerAccessLost extends MusicFolderPickerState {
  const MusicFolderPickerAccessLost();
}

class MusicFolderPickerFailed extends MusicFolderPickerState {
  const MusicFolderPickerFailed(this.error);

  final Object error;
}

class MusicFolderPickerLoaded extends MusicFolderPickerState {
  const MusicFolderPickerLoaded({
    required this.folders,
    required this.tickedPaths,
    required this.savedPaths,
    this.notMusicKinds = const {},
    this.addedPlaces = const [],
    this.removedDefaults = const [],
  });

  /// Every folder that directly holds songs, sorted by path.
  final List<MusicFolder> folders;

  /// [MusicFolder.path] of the ticked folders.
  final Set<String> tickedPaths;

  /// The folders saved in the database, to tell whether the ticks changed.
  final Set<String> savedPaths;

  /// On the first start: [MusicFolder.path] → what the folder looks like instead of music
  /// ("ringtones"). These folders start unticked. Empty once folders are saved.
  final Map<String, String> notMusicKinds;

  /// The folders the user added to "Places to look for music" (`Podcasts/`). Music and Download
  /// are places from the start and are not in this list.
  final List<String> addedPlaces;

  /// Those of Music and Download that the user removed from the places.
  final List<String> removedDefaults;

  bool get isMusicOff => removedDefaults.contains(defaultMusicPlaces.first);

  /// The folders in [place], itself included (the folder list holds only places' folders).
  List<MusicFolder> foldersInPlace(String place) => [
    for (final folder in folders)
      if (isInMusicPlaces(folder.relativePath, [place])) folder,
  ];

  /// Songs in [place] and the folders inside it.
  int songsInPlace(String place) => foldersInPlace(place).map((folder) => folder.songCount).sum;

  bool get hasUnsavedChanges => !const SetEquality<String>().equals(tickedPaths, savedPaths);

  int get tickedSongCount =>
      folders.where((f) => tickedPaths.contains(f.path)).map((f) => f.songCount).sum;

  int get skippedFolderCount => folders.length - tickedFolderCount;

  int get tickedFolderCount => folders.where((f) => tickedPaths.contains(f.path)).length;

  int get skippedSongCount => folders.map((f) => f.songCount).sum - tickedSongCount;

  /// The same counts for the saved folders: the library as it is until the next rescan.
  int get savedSongCount =>
      folders.where((f) => savedPaths.contains(f.path)).map((f) => f.songCount).sum;

  int get savedSkippedFolderCount => folders.where((f) => !savedPaths.contains(f.path)).length;

  int get savedSkippedSongCount => folders.map((f) => f.songCount).sum - savedSongCount;

  MusicFolderPickerLoaded copyWith({
    List<MusicFolder>? folders,
    Set<String>? tickedPaths,
    Set<String>? savedPaths,
    List<String>? addedPlaces,
    List<String>? removedDefaults,
  }) => MusicFolderPickerLoaded(
    folders: folders ?? this.folders,
    tickedPaths: tickedPaths ?? this.tickedPaths,
    savedPaths: savedPaths ?? this.savedPaths,
    notMusicKinds: notMusicKinds,
    addedPlaces: addedPlaces ?? this.addedPlaces,
    removedDefaults: removedDefaults ?? this.removedDefaults,
  );

  @override
  bool operator ==(Object other) =>
      other is MusicFolderPickerLoaded &&
      const ListEquality<MusicFolder>().equals(other.folders, folders) &&
      const SetEquality<String>().equals(other.tickedPaths, tickedPaths) &&
      const SetEquality<String>().equals(other.savedPaths, savedPaths) &&
      const MapEquality<String, String>().equals(other.notMusicKinds, notMusicKinds) &&
      const ListEquality<String>().equals(other.addedPlaces, addedPlaces) &&
      const ListEquality<String>().equals(other.removedDefaults, removedDefaults);

  @override
  int get hashCode => Object.hash(
    const ListEquality<MusicFolder>().hash(folders),
    const SetEquality<String>().hash(tickedPaths),
    const SetEquality<String>().hash(savedPaths),
    const MapEquality<String, String>().hash(notMusicKinds),
    const ListEquality<String>().hash(addedPlaces),
    const ListEquality<String>().hash(removedDefaults),
  );
}
