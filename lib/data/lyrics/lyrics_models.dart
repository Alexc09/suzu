import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';

/// Where a song's lyrics came from.
enum LyricsSource {
  /// The `.lrc` file next to the song.
  lrcFile,

  /// The song's own tags (USLT / ©lyr / LYRICS, or ID3 SYLT).
  embeddedTag,

  /// An online lookup on LRCLIB, saved on the phone.
  lrclib,
}

/// One word (or syllable) of a line, with the time it is sung. Karaoke fills it from
/// [startMs] to [endMs].
@immutable
class LyricWord {
  const LyricWord({
    required this.text,
    required this.startMs,
    required this.endMs,
  });

  /// The text as written, spaces included, so a line's words joined give the line.
  final String text;
  final int startMs;
  final int endMs;

  @override
  bool operator ==(Object other) =>
      other is LyricWord &&
      other.text == text &&
      other.startMs == startMs &&
      other.endMs == endMs;

  @override
  int get hashCode => Object.hash(text, startMs, endMs);

  @override
  String toString() => 'LyricWord("$text", $startMs–$endMs)';
}

/// One line of synced lyrics, or an instrumental gap ([isGap]) shown as three dots that fill
/// as the gap passes.
@immutable
class LyricLine {
  const LyricLine({
    required this.startMs,
    this.endMs,
    this.text = '',
    this.words = const [],
    this.translation,
    this.isGap = false,
  });

  const LyricLine.gap({required this.startMs, this.endMs})
    : text = '',
      words = const [],
      translation = null,
      isGap = true;

  /// Below 0 for a line that a cut of the song's start goes through (`lyricsAfterCut`).
  final int startMs;

  /// When the line stops: the next line's start. Null only for the last line when nothing says
  /// when it ends (the song's end is then the best guess).
  final int? endMs;
  final String text;

  /// Word timings (enhanced LRC or word-level SYLT); empty when the file has none.
  final List<LyricWord> words;

  /// The second line with the same time in the file (see `synced_lines_builder.dart`).
  final String? translation;
  final bool isGap;

  bool get hasWordTiming => words.isNotEmpty;

  @override
  bool operator ==(Object other) =>
      other is LyricLine &&
      other.startMs == startMs &&
      other.endMs == endMs &&
      other.text == text &&
      const ListEquality<LyricWord>().equals(other.words, words) &&
      other.translation == translation &&
      other.isGap == isGap;

  @override
  int get hashCode => Object.hash(
    startMs,
    endMs,
    text,
    Object.hashAll(words),
    translation,
    isGap,
  );

  @override
  String toString() => isGap
      ? 'LyricLine.gap($startMs–$endMs)'
      : 'LyricLine($startMs–$endMs, "$text"'
            '${translation == null ? '' : ' / "$translation"'}'
            '${words.isEmpty ? '' : ', ${words.length} words'})';
}

/// A song's lyrics: [SyncedLyrics] (timed lines) or [PlainLyrics] (text without times).
@immutable
sealed class SongLyrics {
  const SongLyrics(this.source);

  final LyricsSource source;

  bool get isSynced;
  bool get hasWordTiming;
  bool get hasTranslation;

  /// The same lyrics marked as coming from [source].
  SongLyrics withSource(LyricsSource source);
}

/// Timed lines, sorted by start time, instrumental gaps included.
final class SyncedLyrics extends SongLyrics {
  SyncedLyrics({required LyricsSource source, required List<LyricLine> lines})
    : lines = List.unmodifiable(lines),
      super(source);

  final List<LyricLine> lines;

  @override
  bool get isSynced => true;

  @override
  bool get hasWordTiming => lines.any((line) => line.hasWordTiming);

  @override
  bool get hasTranslation => lines.any((line) => line.translation != null);

  @override
  SyncedLyrics withSource(LyricsSource source) =>
      SyncedLyrics(source: source, lines: lines);

  @override
  bool operator ==(Object other) =>
      other is SyncedLyrics &&
      other.source == source &&
      const ListEquality<LyricLine>().equals(other.lines, lines);

  @override
  int get hashCode => Object.hash(source, Object.hashAll(lines));

  @override
  String toString() => 'SyncedLyrics($source, $lines)';
}

/// Lyrics without times. An empty string in [lines] is a verse break.
final class PlainLyrics extends SongLyrics {
  PlainLyrics({required LyricsSource source, required List<String> lines})
    : lines = List.unmodifiable(lines),
      super(source);

  final List<String> lines;

  @override
  bool get isSynced => false;

  @override
  bool get hasWordTiming => false;

  @override
  bool get hasTranslation => false;

  @override
  PlainLyrics withSource(LyricsSource source) =>
      PlainLyrics(source: source, lines: lines);

  @override
  bool operator ==(Object other) =>
      other is PlainLyrics &&
      other.source == source &&
      const ListEquality<String>().equals(other.lines, lines);

  @override
  int get hashCode => Object.hash(source, Object.hashAll(lines));

  @override
  String toString() => 'PlainLyrics($source, $lines)';
}

/// What the lyrics code needs to know about a song. Built from the library's `Song` row with
/// `LyricsTrack.fromSong` (lyrics_track.dart).
@immutable
class LyricsTrack {
  const LyricsTrack({
    required this.songId,
    required this.mediaStoreId,
    required this.path,
    required this.title,
    required this.artist,
    required this.album,
    required this.durationMs,
  });

  /// Our database id.
  final int songId;
  final int mediaStoreId;
  final String path;
  final String title;
  final String artist;
  final String album;
  final int durationMs;

  /// Whether [album] is only the folder's name, which Android gives for a file without an album
  /// tag. It can be private ("Anna's wedding"), so it never leaves the phone.
  bool get isAlbumFromFolder {
    final places = path.split('/');
    return places.length > 1 && places[places.length - 2] == album.trim();
  }

  /// Changes whenever a tag the online lookup used changes, so an edited tag misses the cache.
  String get signature =>
      '${title.trim()}\u0000${artist.trim()}\u0000${(durationMs / 1000).round()}';
}
