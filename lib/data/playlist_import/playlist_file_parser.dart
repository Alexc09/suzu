import 'package:flutter/foundation.dart';

/// One song line of an M3U or M3U8 file, with what its `#EXTINF` line said about it.
@immutable
class PlaylistFileEntry {
  const PlaylistFileEntry({
    required this.location,
    required this.displayName,
    this.durationSeconds,
  });

  /// The line as written in the file (outer spaces trimmed): a path or a `file://` URI.
  final String location;

  /// The `#EXTINF` title ("Artist - Title"), else the file name without its extension. Shown in
  /// the "Not on this phone" list.
  final String displayName;

  /// The `#EXTINF` length; null when there is none or it is -1 (unknown).
  final int? durationSeconds;

  @override
  bool operator ==(Object other) =>
      other is PlaylistFileEntry &&
      other.location == location &&
      other.displayName == displayName &&
      other.durationSeconds == durationSeconds;

  @override
  int get hashCode => Object.hash(location, displayName, durationSeconds);

  @override
  String toString() => 'PlaylistFileEntry($location, $displayName, $durationSeconds)';
}

/// The song lines of an M3U or M3U8 file, in file order. Blank lines and `#` lines are skipped,
/// except `#EXTINF:<seconds>,<title>`, which describes the next song line. Handles `\r\n` and
/// `\r` line ends and a leading byte order mark. Never throws.
List<PlaylistFileEntry> parsePlaylistText(String text) {
  final entries = <PlaylistFileEntry>[];
  ({int? seconds, String? title})? pendingInfo;
  for (final rawLine in text.split(_lineBreak)) {
    final line = rawLine.replaceAll(_byteOrderMark, '').trim();
    if (line.isEmpty) continue;
    if (line.toUpperCase().startsWith(_extInfTag)) {
      pendingInfo = _parseExtInf(line.substring(_extInfTag.length));
      continue;
    }
    if (line.startsWith('#')) continue;
    final title = pendingInfo?.title;
    entries.add(
      PlaylistFileEntry(
        location: line,
        displayName: title == null || title.isEmpty ? _fileNameWithoutExtension(line) : title,
        durationSeconds: pendingInfo?.seconds,
      ),
    );
    pendingInfo = null;
  }
  return entries;
}

final RegExp _lineBreak = RegExp(r'\r\n|\r|\n');
const String _byteOrderMark = '\uFEFF';
const String _extInfTag = '#EXTINF:';

/// "-1 tvg-id=x,Artist - Title" → length null, title "Artist - Title". The length is the number
/// before the first space or comma; anything after it up to the first comma is attributes.
({int? seconds, String? title}) _parseExtInf(String rest) {
  final comma = rest.indexOf(',');
  final lengthPart = (comma < 0 ? rest : rest.substring(0, comma)).trim().split(' ').first;
  final seconds = double.tryParse(lengthPart);
  return (
    seconds: seconds == null || seconds < 0 ? null : seconds.round(),
    title: comma < 0 ? null : rest.substring(comma + 1).trim(),
  );
}

String _fileNameWithoutExtension(String location) {
  final segments = location.split(_pathSeparator).where((s) => s.isNotEmpty);
  final fileName = segments.isEmpty ? location : segments.last;
  final dot = fileName.lastIndexOf('.');
  return dot > 0 ? fileName.substring(0, dot) : fileName;
}

final RegExp _pathSeparator = RegExp(r'[\\/]');

/// Where a song line points, as path segments ("Music", "K-Pop", "a.mp3").
@immutable
class PlaylistLocation {
  const PlaylistLocation({required this.segments, required this.isAbsolute});

  /// The path's folders and file name; `.` and `..` already resolved where possible.
  final List<String> segments;

  /// True for paths from the root ("/storage/emulated/0/…", `file:///…`).
  final bool isAbsolute;

  /// The path as `/a/b/c.mp3`, to compare with a song's full path.
  String get absolutePath => '/${segments.join('/')}';
}

/// Splits a song line into path segments: `file://` URIs are percent-decoded, Windows
/// backslashes count as slashes, `.` is dropped and `..` removes the folder before it (or is
/// dropped at the start of a relative path, whose base folder is unknown). Null for lines that
/// can't point to a file on this phone (http and other URLs) or hold no path at all.
PlaylistLocation? playlistLocationOf(String location) {
  var path = location;
  final fileUri = _fileUriPrefix.firstMatch(path);
  if (fileUri != null) {
    path = path.substring(fileUri.end);
    try {
      path = Uri.decodeComponent(path);
    } on ArgumentError {
      // A stray "%" that isn't an escape: keep the path as written.
    } on FormatException {
      // Escapes that aren't UTF-8: keep the path as written.
    }
  } else if (_otherUrlScheme.hasMatch(path)) {
    return null;
  }
  path = path.replaceAll('\\', '/');
  final segments = <String>[];
  for (final segment in path.split('/')) {
    if (segment.isEmpty || segment == '.') continue;
    if (segment == '..') {
      if (segments.isNotEmpty) segments.removeLast();
      continue;
    }
    segments.add(segment);
  }
  if (segments.isEmpty) return null;
  return PlaylistLocation(segments: segments, isAbsolute: path.startsWith('/'));
}

/// `file:`, then an optional `//host` ("file:///a", "file://localhost/a", "file:/a").
final RegExp _fileUriPrefix = RegExp(r'^file:(//[^/]*)?', caseSensitive: false);

/// `http://`, `content://` and other URL schemes (two letters or more, so "C:\" is a path).
final RegExp _otherUrlScheme = RegExp(r'^[a-z][a-z0-9+.-]+://', caseSensitive: false);
