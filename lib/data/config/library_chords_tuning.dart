part of 'tuning.dart';

/// "Analyse chords for all songs" (lib/data/library_chords/).
class LibraryChordsTuning {
  const LibraryChordsTuning({
    this.longestSongMinutes = 60,
    this.fastWorkPerMusic = 0.053,
    this.detailedWorkPerMusic = 0.86,
    this.saveBatchFastSongCount = 5,
  });

  factory LibraryChordsTuning._read(_Reader r) {
    const d = LibraryChordsTuning();
    return LibraryChordsTuning(
      longestSongMinutes: r.integer('longestSongMinutes', d.longestSongMinutes, min: 1, max: 600),
      fastWorkPerMusic: r.number('fastWorkPerMusic', d.fastWorkPerMusic, min: 0.001, max: 10),
      detailedWorkPerMusic: r.number(
        'detailedWorkPerMusic',
        d.detailedWorkPerMusic,
        min: 0.001,
        max: 10,
      ),
      saveBatchFastSongCount: r.integer(
        'saveBatchFastSongCount',
        d.saveBatchFastSongCount,
        min: 1,
        max: 100,
      ),
    );
  }

  /// Longer songs are left out; one of exactly this length is not.
  final int longestSongMinutes;

  /// Work for each second of music, until the phone has measured its own speed.
  final double fastWorkPerMusic;
  final double detailedWorkPerMusic;

  /// Fast chords are saved this many songs at a time; Detailed chords one by one.
  final int saveBatchFastSongCount;
}
