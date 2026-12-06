import 'package:flutter/foundation.dart';

import 'playlist_file_parser.dart';

/// What importing one playlist file did, for the result sheet.
sealed class PlaylistImportResult {
  const PlaylistImportResult();
}

/// The file has no song lines (damaged, empty or not a playlist), or couldn't be read. No
/// playlist was made. "Couldn’t read “Gym mix.m3u8”".
@immutable
class PlaylistImportUnreadable extends PlaylistImportResult {
  const PlaylistImportUnreadable({required this.fileName});

  /// The picked file's name, as shown by Android's picker.
  final String fileName;
}

/// The file listed songs, and at least one was found: a playlist was made.
@immutable
class PlaylistImportDone extends PlaylistImportResult {
  const PlaylistImportDone({
    required this.playlistId,
    required this.playlistName,
    required this.baseName,
    required this.songCount,
    required this.lineCount,
    required this.missing,
  });

  final int playlistId;

  /// Songs in the new playlist (each found song once).
  final int songCount;

  /// The new playlist's name: [baseName], or "[baseName] 2" when that was taken.
  final String playlistName;

  /// The file name without .m3u or .m3u8.
  final String baseName;

  /// Song lines in the file (a song listed twice counts twice).
  final int lineCount;

  /// Lines whose songs are not on this phone, in file order.
  final List<PlaylistFileEntry> missing;

  int get foundCount => lineCount - missing.length;

  /// The name was taken, so the playlist got a number ("You already have a playlist called …").
  bool get wasRenamed => playlistName != baseName;
}

/// The file listed songs, but none of them is on this phone. No playlist was made.
@immutable
class PlaylistImportNothingFound extends PlaylistImportResult {
  const PlaylistImportNothingFound({
    required this.baseName,
    required this.lineCount,
    required this.missing,
  });

  final String baseName;
  final int lineCount;
  final List<PlaylistFileEntry> missing;
}
