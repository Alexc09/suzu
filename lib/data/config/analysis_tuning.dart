part of 'tuning.dart';

/// On-phone song analysis.
class AnalysisTuning {
  const AnalysisTuning({this.saveBatchSongCount = 20});

  factory AnalysisTuning._read(_Reader r) => AnalysisTuning(
    saveBatchSongCount: r.integer(
      'saveBatchSongCount',
      const AnalysisTuning().saveBatchSongCount,
      min: 1,
      max: 1000,
    ),
  );

  /// Analysed songs are saved (and screens redraw) this many at a time.
  final int saveBatchSongCount;
}
