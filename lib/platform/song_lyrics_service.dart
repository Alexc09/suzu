import 'package:flutter/foundation.dart';

/// One line of lyrics with its start time, as stored in a tag (ID3 SYLT).
@immutable
class TimedLyricText {
  const TimedLyricText({required this.startMs, required this.text});

  final int startMs;
  final String text;

  @override
  bool operator ==(Object other) =>
      other is TimedLyricText && other.startMs == startMs && other.text == text;

  @override
  int get hashCode => Object.hash(startMs, text);
}

/// The lyrics the phone holds for one song, raw, as the platform read them. Parsing (LRC,
/// enhanced LRC) happens in Dart (lib/data/lyrics). Every field is null when that source has
/// nothing.
@immutable
class SongLyricsFiles {
  const SongLyricsFiles({
    this.lrcFileText,
    this.embeddedText,
    this.embeddedTimedLines,
  });

  static const SongLyricsFiles none = SongLyricsFiles();

  /// The text of the `.lrc` file next to the song (same name, `.lrc` ending).
  final String? lrcFileText;

  /// Unsynced lyrics from the song's tags: ID3 USLT, MP4 `©lyr`, or a Vorbis/FLAC `LYRICS` /
  /// `UNSYNCEDLYRICS` comment. Some files keep LRC text here, so Dart tries the LRC parser
  /// on it first.
  final String? embeddedText;

  /// Synced lyrics from the song's tags (ID3 SYLT), in file order.
  final List<TimedLyricText>? embeddedTimedLines;

  bool get isEmpty =>
      lrcFileText == null &&
      embeddedText == null &&
      (embeddedTimedLines == null || embeddedTimedLines!.isEmpty);
}

/// Reads the lyrics that sit on the phone with a song: the `.lrc` file next to it and the
/// lyrics inside its tags. Never uses the network.
abstract interface class SongLyricsService {
  /// What the phone has for the song. A file that cannot be read counts as missing; it never
  /// throws for that.
  Future<SongLyricsFiles> readLyrics({
    required int mediaStoreId,
    required String path,
  });

  /// Whether `.lrc` files next to songs can be read. On Android 11 and later the music
  /// permission covers audio files only, so this may need a folder the user picked.
  Future<bool> canReadLyricsFiles();

  /// Asks the user to pick their music folder so `.lrc` files in it can be read. Returns
  /// whether access was granted.
  Future<bool> requestLyricsFilesAccess();
}
