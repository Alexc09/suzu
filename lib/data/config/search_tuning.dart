part of 'tuning.dart';

/// The Search tab (spec §4.9, §6.6): typo forgiveness, scores, group sizes and the lyrics delay.
class SearchTuning {
  const SearchTuning({
    this.typoMaxEdits = 1,
    this.typoMinWordLength = 4,
    this.typoMinPrefixLength = 3,
    this.scoreFieldStart = 4,
    this.scoreWordStart = 3,
    this.scoreInsideWord = 2,
    this.scoreTypoWord = 1,
    this.scoreTypoWordStart = 0.8,
    this.titleBonus = 0.5,
    this.folderWeight = 0.5,
    this.songsShown = 4,
    this.artistsShown = 3,
    this.albumsShown = 3,
    this.playlistsShown = 3,
    this.labelsShown = 3,
    this.lyricsShown = 3,
    this.lyricsDelayMs = 600,
    this.maxLyricResults = 200,
  });

  factory SearchTuning._read(_Reader r) {
    const d = SearchTuning();
    double score(String key, double fallback) =>
        r.number(key, fallback, min: 0, max: 100);
    int shown(String key, int fallback) =>
        r.integer(key, fallback, min: 1, max: 100);
    return SearchTuning(
      typoMaxEdits: r.integer('typoMaxEdits', d.typoMaxEdits, min: 0, max: 2),
      typoMinWordLength: r.integer(
        'typoMinWordLength',
        d.typoMinWordLength,
        min: 2,
        max: 20,
      ),
      typoMinPrefixLength: r.integer(
        'typoMinPrefixLength',
        d.typoMinPrefixLength,
        min: 1,
        max: 20,
      ),
      scoreFieldStart: score('scoreFieldStart', d.scoreFieldStart),
      scoreWordStart: score('scoreWordStart', d.scoreWordStart),
      scoreInsideWord: score('scoreInsideWord', d.scoreInsideWord),
      scoreTypoWord: score('scoreTypoWord', d.scoreTypoWord),
      scoreTypoWordStart: score('scoreTypoWordStart', d.scoreTypoWordStart),
      titleBonus: r.number('titleBonus', d.titleBonus, min: 0, max: 10),
      folderWeight: r.number('folderWeight', d.folderWeight, min: 0, max: 1),
      songsShown: shown('songsShown', d.songsShown),
      artistsShown: shown('artistsShown', d.artistsShown),
      albumsShown: shown('albumsShown', d.albumsShown),
      playlistsShown: shown('playlistsShown', d.playlistsShown),
      labelsShown: shown('labelsShown', d.labelsShown),
      lyricsShown: shown('lyricsShown', d.lyricsShown),
      lyricsDelayMs: r.integer(
        'lyricsDelayMs',
        d.lyricsDelayMs,
        min: 0,
        max: 5000,
      ),
      maxLyricResults: r.integer(
        'maxLyricResults',
        d.maxLyricResults,
        min: 1,
        max: 10000,
      ),
    );
  }

  /// A query word may be this many typos (wrong, missing, extra or swapped neighbour letters)
  /// away from a word. 0 turns typo forgiveness off.
  final int typoMaxEdits;

  /// Only query words at least this long forgive typos.
  final int typoMinWordLength;

  /// A typo match on the start of a longer word covers at least this many letters.
  final int typoMinPrefixLength;

  /// Score of one query word: the field (title, artist …) starts with it.
  final double scoreFieldStart;

  /// …a word in the field starts with it.
  final double scoreWordStart;

  /// …it is inside a word.
  final double scoreInsideWord;

  /// …a whole word is a typo away.
  final double scoreTypoWord;

  /// …the start of a word is a typo away.
  final double scoreTypoWordStart;

  /// Added when the match is in the title (or the name of an artist, album …).
  final double titleBonus;

  /// A match in the song's folder name scores this share of a title, artist or album match.
  final double folderWeight;

  /// Results each group shows before "See all".
  final int songsShown;
  final int artistsShown;
  final int albumsShown;
  final int playlistsShown;
  final int labelsShown;
  final int lyricsShown;

  /// Lyrics are searched this long after the last key press ("Searching lyrics…" meanwhile).
  final int lyricsDelayMs;

  /// At most this many lyric lines are listed.
  final int maxLyricResults;
}
