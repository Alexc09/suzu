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
