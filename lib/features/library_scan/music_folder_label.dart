/// How a picked folder reads on screen, from its relative path (`Music/Anime/Openings/`): the
/// top folder (`Music`) and the folders under it (`[Anime, Openings]`, empty for the top folder
/// itself, which the screen calls "Songs directly in Music"). The screen joins [subFolders] with
/// its localized separator.
({String topFolder, List<String> subFolders}) musicFolderLabel(
  String relativePath,
) {
  final parts = relativePath
      .split('/')
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return (topFolder: '', subFolders: const []);
  return (topFolder: parts.first, subFolders: parts.skip(1).toList());
}
