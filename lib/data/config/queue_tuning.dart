part of 'tuning.dart';

/// The Queue page (spec §4.17) and shuffle.
class QueueTuning {
  const QueueTuning({
    this.pageSize = 30,
    this.similarityShuffleTopCount = 3,
    this.similarityShuffleFitInPercent = 30,
  });

  factory QueueTuning._read(_Reader r) {
    const d = QueueTuning();
    return QueueTuning(
      pageSize: r.integer('pageSize', d.pageSize, min: 1, max: 1000),
      similarityShuffleTopCount: r.integer(
        'similarityShuffleTopCount',
        d.similarityShuffleTopCount,
        min: 1,
        max: 100,
      ),
      similarityShuffleFitInPercent: r.integer(
        'similarityShuffleFitInPercent',
        d.similarityShuffleFitInPercent,
        min: 0,
        max: 100,
      ),
    );
  }

  /// Up next shows this many songs, then "Show 30 more" adds as many again.
  final int pageSize;

  /// "Shuffle by similarity" picks each next song at random among this many songs most similar
  /// to the one before (1 = always the most similar).
  final int similarityShuffleTopCount;

  /// "Shuffle by similarity" keeps this share of the songs for last and puts each of them between
  /// the two songs where it fits best (0 = none).
  final int similarityShuffleFitInPercent;
}
