import '../../platform/song_lyrics_service.dart';
import 'lrc_parser.dart';
import 'lyrics_models.dart';
import 'lyrics_text_parser.dart';
import 'sylt_parser.dart';

/// Which lyrics of the song the lyrics page shows although its tags hold [text]: the `.lrc` file
/// next to it, or lyrics with times in the tags. Null when it shows [text]. The order is
/// `LyricsRepository.lyricsFor`'s.
LyricsSource? lyricsShownInstead(SongLyricsFiles files, String text) {
  if (files.lrcFileText case final lrc?
      when parseLyricsText(lrc, source: LyricsSource.lrcFile) != null) {
    return LyricsSource.lrcFile;
  }
  final timed = files.embeddedTimedLines;
  if (timed == null || parseLrc(text, source: LyricsSource.embeddedTag) != null) return null;
  return parseSylt(timed)?.source;
}
