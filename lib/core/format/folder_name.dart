/// A song's folder as Library › Folders, Home and Search name it: its path below the top music
/// folder. "Music/Anime/OST/" → "Anime/OST"; "Music/" → "" (shown as "(Music root)").
String folderName(String relativePath) {
  final parts = relativePath.split('/').where((p) => p.isNotEmpty).toList();
  return parts.length <= 1 ? '' : parts.sublist(1).join('/');
}
