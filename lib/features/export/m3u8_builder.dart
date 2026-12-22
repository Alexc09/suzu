import 'package:path/path.dart' as p;

/// Pure M3U8 building for Export (spec §4.29, rules §6.15, decision §0 "each song keeps its real
/// path"). No Flutter, no platform: everything here is unit tested.

/// Who will open the file ("Who will open the file?" in the Export sheet).
enum ExportTarget {
  /// "For another app on this phone": each song's real absolute path. The default.
  thisPhone,

  /// "For a computer": paths relative to the folder the file is saved in, so the list still
  /// works after the whole Music folder is copied over.
  computer,
}

/// One song as the file needs it.
class ExportSong {
  const ExportSong({
    required this.title,
    required this.artist,
    required this.durationMs,
    required this.absolutePath,
    this.mediaStoreId = 0,
  });

  final String title;

  /// Empty when unknown (MediaStore's `<unknown>` becomes '').
  final String artist;
  final int durationMs;

  /// The song's real path on the phone, e.g. `/storage/emulated/0/Music/K-Pop/a.mp3`.
  final String absolutePath;

  /// For reading the file itself ("Playlist and its songs").
  final int mediaStoreId;
}

/// Android's primary shared storage. Songs on it can get paths relative to a save folder there.
const String primaryStorageRoot = '/storage/emulated/0';

/// The default save folder, relative to [primaryStorageRoot] (spec §4.29 "Save to").
const String defaultExportRelativeFolder = 'Music/Playlists';

/// A folder the files are saved in.
class ExportFolder {
  const ExportFolder({required this.label, this.storageRoot, this.relativePath, this.platformUri});

  /// The default: Music/Playlists on the phone's main storage.
  static const ExportFolder musicPlaylists = ExportFolder(
    label: defaultExportRelativeFolder,
    storageRoot: primaryStorageRoot,
    relativePath: defaultExportRelativeFolder,
  );

  /// What the sheet shows after "Save to", e.g. `Music/Playlists`.
  final String label;

  /// The storage volume the folder is on, e.g. `/storage/emulated/0`. Null when the folder
  /// picker returned a place without a file path (a cloud provider): then "For a computer"
  /// falls back to absolute paths.
  final String? storageRoot;

  /// The folder from [storageRoot], e.g. `Music/Playlists`.
  final String? relativePath;

  /// The Storage Access Framework tree URI from the folder picker; null for the default folder
  /// until the user picks one (the platform side then asks for it).
  final String? platformUri;

  String? get absolutePath {
    final root = storageRoot;
    final relative = relativePath;
    if (root == null || relative == null) return null;
    return p.posix.normalize(p.posix.join(root, relative));
  }

  @override
  bool operator ==(Object other) =>
      other is ExportFolder &&
      other.label == label &&
      other.storageRoot == storageRoot &&
      other.relativePath == relativePath &&
      other.platformUri == platformUri;

  @override
  int get hashCode => Object.hash(label, storageRoot, relativePath, platformUri);
}

/// One file to save or share.
class PlaylistFile {
  const PlaylistFile({required this.fileName, required this.text, required this.songCount});

  final String fileName;

  /// UTF-8 M3U8 text.
  final String text;
  final int songCount;

  @override
  bool operator ==(Object other) =>
      other is PlaylistFile &&
      other.fileName == fileName &&
      other.text == text &&
      other.songCount == songCount;

  @override
  int get hashCode => Object.hash(fileName, text, songCount);
}

/// Characters that file systems refuse; each becomes a space (spec §6.15 `fileName`).
final RegExp _forbiddenFileNameCharacters = RegExp(r'[\\/:*?"<>|]');
final RegExp _lineBreaks = RegExp(r'[\r\n]+');
final RegExp _repeatedSpaces = RegExp(r'\s+');

/// Longest file name before the extension, in characters (spec §6.15).
const int maxExportFileNameCharacters = 60;
const String m3u8Extension = '.m3u8';

/// `Road trip` → `Road trip.m3u8`. Forbidden characters become spaces, the name is cut to
/// [maxExportFileNameCharacters] characters (never inside a character), and [fallbackName] is
/// used when nothing is left.
String exportFileName(String title, {required String fallbackName}) {
  final cleaned = title
      .replaceAll(_forbiddenFileNameCharacters, ' ')
      .replaceAll(_repeatedSpaces, ' ')
      .trim();
  final runes = cleaned.runes.toList();
  final cut = runes.length > maxExportFileNameCharacters
      ? String.fromCharCodes(runes.take(maxExportFileNameCharacters)).trim()
      : cleaned;
  return '${cut.isEmpty ? fallbackName : cut}$m3u8Extension';
}

/// File names for several playlists: a name already used gets " (2)", " (3)" … so no file
/// overwrites another in one export.
List<String> uniqueExportFileNames(List<String> titles, {required String fallbackName}) {
  final used = <String>{};
  final names = <String>[];
  for (final title in titles) {
    final name = exportFileName(title, fallbackName: fallbackName);
    final stem = name.substring(0, name.length - m3u8Extension.length);
    var candidate = name;
    for (var n = 2; used.contains(candidate.toLowerCase()); n++) {
      candidate = '$stem ($n)$m3u8Extension';
    }
    used.add(candidate.toLowerCase());
    names.add(candidate);
  }
  return names;
}

/// The path line for [song]: its real path for [ExportTarget.thisPhone]; for
/// [ExportTarget.computer] the path relative to [folder] when both are on the same storage
/// volume, else the real path (a song on an SD card keeps its own path, decision §0).
String exportSongPath(ExportSong song, ExportTarget target, ExportFolder folder) {
  if (target == ExportTarget.thisPhone) return song.absolutePath;
  final folderPath = folder.absolutePath;
  final root = folder.storageRoot;
  if (folderPath == null || root == null || !p.posix.isWithin(root, song.absolutePath)) {
    return song.absolutePath;
  }
  return relativePathLine(p.posix.relative(song.absolutePath, from: folderPath));
}

/// What a reader takes for a comment (`#`) or cuts off (spaces, a byte order mark) at the start of
/// a line.
final RegExp _lostAtLineStart = RegExp(r'^[#\s\uFEFF]');

/// The line for a song's relative [path]: with `./` before it when its first character would be
/// lost.
String relativePathLine(String path) => _lostAtLineStart.hasMatch(path) ? './$path' : path;

/// `#EXTINF:<seconds>,<Artist - >Title` (no artist part when it is unknown).
String extinfLine(ExportSong song) {
  final seconds = (song.durationMs / Duration.millisecondsPerSecond).round();
  final artist = song.artist.trim();
  final name = artist.isEmpty ? song.title : '$artist - ${song.title}';
  // A line break in a tag would start a line of its own.
  return '#EXTINF:$seconds,${name.replaceAll(_lineBreaks, ' ')}';
}

/// The two lines one song takes in the file.
List<String> songLines(ExportSong song, ExportTarget target, ExportFolder folder) => [
  extinfLine(song),
  exportSongPath(song, target, folder),
];

const String m3uHeader = '#EXTM3U';

/// The whole file: `#EXTM3U`, then two lines per song, each line ending in `\n`.
String buildM3u8(List<ExportSong> songs, ExportTarget target, ExportFolder folder) {
  final buffer = StringBuffer()..writeln(m3uHeader);
  for (final song in songs) {
    for (final line in songLines(song, target, folder)) {
      buffer.writeln(line);
    }
  }
  return buffer.toString();
}

/// How many songs the preview shows ("What the file looks like").
const int previewSongCount = 2;

/// The preview: `#EXTM3U` and the lines of the first [previewSongCount] songs.
List<String> previewLines(List<ExportSong> songs, ExportTarget target, ExportFolder folder) => [
  m3uHeader,
  for (final song in songs.take(previewSongCount)) ...songLines(song, target, folder),
];
