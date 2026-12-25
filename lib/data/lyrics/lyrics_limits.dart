/// How much lyrics this app reads. Anyone can publish lyrics or put them in a song file, and a
/// small crafted text can grow to gigabytes or hold the phone up for seconds. All the numbers are
/// far above any real song; lyrics over one count as no lyrics, so the next source is tried.
library;

/// Longest lyrics text of any source, in characters, also with its repeated lines written out.
/// A full song's LRC is a few thousand. `LyricsText.MAX_LYRICS_BYTES` is the same in Kotlin.
const int maxLyricsLength = 512 * 1024;

/// Most timed lines, a line sung at several times counted once for each. The lyrics page builds
/// all of them at once; a five-hour recording with a line every four seconds still fits.
const int maxTimedLines = 5000;

/// Most timed words, repeated lines counted as above.
const int maxTimedWords = 50000;

/// Most entries (lines, words or syllables) of synced lyrics in a song's tags.
/// `Id3LyricsFrames.MAX_SYNCED_ENTRIES` is the same in Kotlin.
const int maxSyltEntries = 10000;

/// Longest line. The lyrics page lays a line out in one go, which takes seconds for a line of
/// hundreds of thousands of letters. All of a song's words on one line still fit.
const int maxLyricLineLength = 5000;

/// Counts the timed lines of one lyrics text as they are read, before they are written out.
class TimedLyricsBudget {
  int _linesLeft = maxTimedLines;
  int _wordsLeft = maxTimedWords;
  int _charactersLeft = maxLyricsLength;

  /// Counts a line with [text] and [wordCount] timed words, sung [times] times. False when the
  /// lyrics are now too much to show.
  bool takes({required String text, required int wordCount, int times = 1}) {
    _linesLeft -= times;
    _wordsLeft -= times * wordCount;
    _charactersLeft -= times * text.length;
    return text.length <= maxLyricLineLength &&
        _linesLeft >= 0 &&
        _wordsLeft >= 0 &&
        _charactersLeft >= 0;
  }
}
