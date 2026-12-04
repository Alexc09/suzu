import 'package:flutter/foundation.dart';

/// A folder on the phone that directly holds songs, for the folder picker.
@immutable
class MusicFolder {
  const MusicFolder({
    required this.path,
    required this.relativePath,
    required this.songCount,
  });

  /// Absolute path without a trailing slash, e.g. `/storage/emulated/0/Music/K-Pop`.
  final String path;

  /// Path from the storage root with a trailing slash, e.g. `Music/K-Pop/`.
  final String relativePath;

  /// Songs directly in this folder, not counting its subfolders.
  final int songCount;

  @override
  bool operator ==(Object other) =>
      other is MusicFolder &&
      other.path == path &&
      other.relativePath == relativePath &&
      other.songCount == songCount;

  @override
  int get hashCode => Object.hash(path, relativePath, songCount);

  @override
  String toString() => 'MusicFolder($relativePath, $songCount songs)';
}
