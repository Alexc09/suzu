import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:music_player/platform/models.dart';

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
  });

  /// Every folder that directly holds songs, sorted by path.
  final List<MusicFolder> folders;

  /// [MusicFolder.path] of the ticked folders.
  final Set<String> tickedPaths;

  /// The folders saved in the database, to tell whether the ticks changed.
  final Set<String> savedPaths;

  bool get hasUnsavedChanges =>
      !const SetEquality<String>().equals(tickedPaths, savedPaths);

  int get tickedSongCount => folders
      .where((f) => tickedPaths.contains(f.path))
      .map((f) => f.songCount)
      .sum;

  int get skippedFolderCount => folders.length - tickedFolderCount;

  int get tickedFolderCount =>
      folders.where((f) => tickedPaths.contains(f.path)).length;

  int get skippedSongCount =>
      folders.map((f) => f.songCount).sum - tickedSongCount;

  MusicFolderPickerLoaded copyWith({
    Set<String>? tickedPaths,
    Set<String>? savedPaths,
  }) => MusicFolderPickerLoaded(
    folders: folders,
    tickedPaths: tickedPaths ?? this.tickedPaths,
    savedPaths: savedPaths ?? this.savedPaths,
  );

  @override
  bool operator ==(Object other) =>
      other is MusicFolderPickerLoaded &&
      const ListEquality<MusicFolder>().equals(other.folders, folders) &&
      const SetEquality<String>().equals(other.tickedPaths, tickedPaths) &&
      const SetEquality<String>().equals(other.savedPaths, savedPaths);

  @override
  int get hashCode => Object.hash(
    const ListEquality<MusicFolder>().hash(folders),
    const SetEquality<String>().hash(tickedPaths),
    const SetEquality<String>().hash(savedPaths),
  );
}
