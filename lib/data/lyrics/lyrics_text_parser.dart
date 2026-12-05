import 'lrc_parser.dart';
import 'lyrics_config.dart';
import 'lyrics_models.dart';
import 'plain_lyrics_parser.dart';

/// Lyrics text of unknown kind: LRC when it has timed lines, else plain text. Null when it
/// holds no words. Never throws.
SongLyrics? parseLyricsText(
  String text, {
  required LyricsSource source,
  LyricsGapConfig gaps = const LyricsGapConfig(),
}) =>
    parseLrc(text, source: source, gaps: gaps) ?? parsePlainLyrics(text, source: source);
