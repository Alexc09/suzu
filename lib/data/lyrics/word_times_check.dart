import 'lrc_parser.dart';
import 'lyrics_models.dart';

/// Whether the line starts of [wordSyncedLrc] agree with [lineSyncedLrc], the line times of the
/// same LRCLIB record. The two can come from different people, and nothing says which one is
/// right, so word times that disagree are not used.
///
/// They disagree when more than [maxFarLinesShare] of the word-synced text's sung lines start
/// over [maxDifferenceMs] from the nearest sung line in [lineSyncedLrc]. Without line times
/// there is nothing to disagree with.
bool wordTimesAgreeWithLineTimes(
  String wordSyncedLrc,
  String? lineSyncedLrc, {
  required int maxDifferenceMs,
  required double maxFarLinesShare,
}) {
  final wordSyncedStarts = _sungLineStarts(wordSyncedLrc);
  final lineSyncedStarts = _sungLineStarts(lineSyncedLrc ?? '');
  if (lineSyncedStarts.isEmpty) return true;
  final farLineCount = wordSyncedStarts
      .where((start) => !lineSyncedStarts.any((other) => (other - start).abs() <= maxDifferenceMs))
      .length;
  return farLineCount <= wordSyncedStarts.length * maxFarLinesShare;
}

List<int> _sungLineStarts(String lrc) => [
  for (final line in parseLrc(lrc, source: LyricsSource.lrclib)?.lines ?? const <LyricLine>[])
    if (!line.isGap) line.startMs,
];
