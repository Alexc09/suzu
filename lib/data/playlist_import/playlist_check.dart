import 'playlist_file_parser.dart';

/// Whether [entries] come from a playlist at all. Any file can be picked, and every line of a
/// letter or a picture would pass for a song line. It is one when at least one line looks like a
/// song ([_looksLikeSong]) and no more than half of them hold characters that no path has (a
/// picture or random bytes can hold a short piece that looks like a path by chance).
bool isPlaylist(List<PlaylistFileEntry> entries) {
  final garbledCount = entries.where((entry) => _control.hasMatch(entry.location)).length;
  return garbledCount * 2 <= entries.length && entries.any(_looksLikeSong);
}

/// It has an `#EXTINF` length, starts like a path or a URL, or ends with a file type (".mp3").
bool _looksLikeSong(PlaylistFileEntry entry) {
  final location = entry.location;
  if (_control.hasMatch(location)) return false;
  return entry.durationSeconds != null ||
      _pathOrUrlStart.hasMatch(location) ||
      _fileType.hasMatch(location);
}

/// Control characters but the tab, and the sign for bytes that are no text.
final RegExp _control = RegExp('[\\x00-\\x08\\x0A-\\x1F\\x7F-\\x9F\\uFFFD]');

/// `/a`, `\a`, `./a`, `../a`, `C:\a`, `file:/a`, `http://a`.
final RegExp _pathOrUrlStart = RegExp(
  r'^(\.{0,2}[\\/]|[a-z]:[\\/]|file:|[a-z][a-z0-9+.-]+://)[^\s]',
  caseSensitive: false,
);

/// ".mp3", ".m4a", ".opus": 2 to 5 letters or digits, at least one letter.
final RegExp _fileType = RegExp(r'[^\s.]\.(?=[a-z0-9]*[a-z])[a-z0-9]{2,5}$', caseSensitive: false);
