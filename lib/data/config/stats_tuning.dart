part of 'tuning.dart';

/// Stats › Listening.
class StatsTuning {
  const StatsTuning({
    this.listeningWeekCount = 4,
    this.mostPlayedSongCount = 5,
    this.topArtistCount = 4,
  });

  factory StatsTuning._read(_Reader r) {
    const d = StatsTuning();
    return StatsTuning(
      listeningWeekCount: r.integer('listeningWeekCount', d.listeningWeekCount, min: 1, max: 52),
      mostPlayedSongCount: r.integer(
        'mostPlayedSongCount',
        d.mostPlayedSongCount,
        min: 1,
        max: 100,
      ),
      topArtistCount: r.integer('topArtistCount', d.topArtistCount, min: 1, max: 100),
    );
  }

  /// Weeks (7-day spans back from now) in "Listening time"; the songs and artists cover the
  /// same span.
  final int listeningWeekCount;
  final int mostPlayedSongCount;
  final int topArtistCount;
}
