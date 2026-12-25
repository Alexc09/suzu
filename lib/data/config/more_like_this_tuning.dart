part of 'tuning.dart';

/// "Play more like this" queue.
class MoreLikeThisTuning {
  const MoreLikeThisTuning({
    this.seedWeight = 0.5,
    this.lastSongWeight = 0.5,
    this.randomness = 0.02,
    this.recentlyPlayedSongCount = 5,
    this.sheetSongCount = 5,
    this.emptyQueueSongCount = 20,
    this.mapSongCount = 40,
  });

  factory MoreLikeThisTuning._read(_Reader r) {
    const d = MoreLikeThisTuning();
    return MoreLikeThisTuning(
      seedWeight: r.number('seedWeight', d.seedWeight, min: 0, max: 1),
      lastSongWeight: r.number('lastSongWeight', d.lastSongWeight, min: 0, max: 1),
      randomness: r.number('randomness', d.randomness, min: 0, max: 1),
      recentlyPlayedSongCount: r.integer(
        'recentlyPlayedSongCount',
        d.recentlyPlayedSongCount,
        min: 0,
        max: 10000,
      ),
      sheetSongCount: r.integer('sheetSongCount', d.sheetSongCount, min: 1, max: 100),
      emptyQueueSongCount: r.integer(
        'emptyQueueSongCount',
        d.emptyQueueSongCount,
        min: 1,
        max: 1000,
      ),
      mapSongCount: r.integer('mapSongCount', d.mapSongCount, min: 1, max: 1000),
    );
  }

  /// Weight of the similarity to the song the queue started from.
  final double seedWeight;

  /// Weight of the similarity to the last song in the queue.
  final double lastSongWeight;

  /// Largest random amount added to a score (0 = no randomness).
  final double randomness;

  /// The queue skips this many most recently played songs.
  final int recentlyPlayedSongCount;

  /// How many songs Now playing's More like this sheet shows and queues (spec §4.14).
  final int sheetSongCount;

  /// How many songs the empty queue's "Play more like this" adds (spec §4.17 "Empty").
  final int emptyQueueSongCount;

  /// How many songs a tap on a song of the music map plays: that song, then songs like it.
  final int mapSongCount;
}
