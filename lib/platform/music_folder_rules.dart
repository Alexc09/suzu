/// Folder rules, the Dart twin of the Kotlin `MusicFolders` object
/// (android/.../library/MusicFolders.kt). The fake library uses them so it
/// filters exactly like the real scan; keep both in step.
library;

const String _separator = '/';

String parentFolder(String filePath) =>
    filePath.substring(0, filePath.lastIndexOf(_separator));

/// True when the file is in a picked folder or one of its subfolders.
/// `Music/K-Pop` does not match `Music/K-Pop Remixes`.
bool isInPickedFolders(String filePath, Iterable<String> pickedFolderPaths) {
  final parent = parentFolder(filePath);
  return pickedFolderPaths.any((picked) {
    final folder = _trimTrailingSeparators(picked);
    return parent == folder || parent.startsWith('$folder$_separator');
  });
}

String _trimTrailingSeparators(String path) {
  var trimmed = path;
  while (trimmed.endsWith(_separator)) {
    trimmed = trimmed.substring(0, trimmed.length - 1);
  }
  return trimmed;
}

/// The places the app looks for music from the start: Music and Download (user decision,
/// 2026-12-06). The user can remove them, so what to look in now is `MusicPlaces.all`.
/// Each is a MediaStore relative path with a trailing slash.
const List<String> defaultMusicPlaces = ['Music/', 'Download/'];

/// [relativePath] (`Podcasts/Old/`, `podcasts`) with one trailing slash.
String normalisePlacePath(String relativePath) {
  final trimmed = _trimTrailingSeparators(relativePath.trim());
  return trimmed.isEmpty ? '' : '$trimmed$_separator';
}

/// True when a folder (its [MusicFolder.relativePath]) is a place or inside one. Case does not
/// matter, because MediaStore keeps the case the file system had. `Music/` does not match
/// `Music Videos/`.
bool isInMusicPlaces(String folderRelativePath, Iterable<String> places) {
  final folder = normalisePlacePath(folderRelativePath).toLowerCase();
  return places.any((place) {
    final prefix = normalisePlacePath(place).toLowerCase();
    return prefix.isNotEmpty && folder.startsWith(prefix);
  });
}

/// True when [a] and [b] are the same place, whatever their case and trailing slashes.
bool isSamePlace(String a, String b) =>
    normalisePlacePath(a).toLowerCase() == normalisePlacePath(b).toLowerCase();

/// The first folder of [relativePath] with a trailing slash (`Podcasts/Old/` gives `Podcasts/`),
/// or null for a file at the storage root.
String? topFolderOf(String relativePath) {
  final folder = normalisePlacePath(relativePath);
  if (folder.isEmpty) return null;
  return folder.substring(0, folder.indexOf(_separator) + 1);
}
