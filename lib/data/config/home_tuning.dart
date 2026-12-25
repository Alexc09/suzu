part of 'tuning.dart';

/// How many songs Home's rows show, and the mix strip rule (spec §4.1, §6.13).
class HomeTuning {
  const HomeTuning({
    this.recentlyPlayedCount = 10,
    this.favouritesCount = 20,
    this.mostPlayedCount = 10,
    this.moreLikeCount = 8,
    this.mixStripSongCount = 8,
    this.row1SearchDepth = 30,
    this.mixStripMaxSongSeconds = 600,
  });

  factory HomeTuning._read(_Reader r) {
    const d = HomeTuning();
    return HomeTuning(
      recentlyPlayedCount: r.integer(
        'recentlyPlayedCount',
        d.recentlyPlayedCount,
        min: 1,
        max: 100,
      ),
      favouritesCount: r.integer('favouritesCount', d.favouritesCount, min: 1, max: 100),
      mostPlayedCount: r.integer('mostPlayedCount', d.mostPlayedCount, min: 1, max: 100),
      moreLikeCount: r.integer('moreLikeCount', d.moreLikeCount, min: 1, max: 100),
      mixStripSongCount: r.integer('mixStripSongCount', d.mixStripSongCount, min: 1, max: 100),
      row1SearchDepth: r.integer('row1SearchDepth', d.row1SearchDepth, min: 1, max: 1000),
      mixStripMaxSongSeconds: r.integer('mixStripMaxSongSeconds', d.mixStripMaxSongSeconds, min: 1),
    );
  }

  /// Songs in the "Recently played" carousel.
  final int recentlyPlayedCount;

  /// Songs in the Favourites strip.
  final int favouritesCount;

  /// Songs in "Most played this month".
  final int mostPlayedCount;

  /// Songs in Row 1, "More like what you played".
  final int moreLikeCount;

  /// Songs in each sound mix strip (the examples count towards it).
  final int mixStripSongCount;

  /// Recently played songs searched for Row 1's song: the newest one with
  /// sound tags. The mix pages use the same number, so "On Home now" matches.
  final int row1SearchDepth;

  /// Files longer than this (medleys) are left out of mix strips.
  final int mixStripMaxSongSeconds;
}
