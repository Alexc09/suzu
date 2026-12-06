import 'dart:typed_data';

import '../config/tuning.dart';
import 'embedding_codec.dart';
import 'similarity.dart';
import 'sound_mixes.dart';

/// A mix with its Home score.
class ScoredMix {
  const ScoredMix(this.mix, this.score);
  final SoundMix mix;
  final double score;

  @override
  String toString() =>
      'ScoredMix(${mix.mixIndex}, ${score.toStringAsFixed(3)})';
}

class HomeMixPick {
  const HomeMixPick({required this.shown, required this.others});

  /// The mixes Home shows (rows 2–3), best first.
  final List<ScoredMix> shown;

  /// Every other mix for "See all mixes", best first (Row 1's mix included).
  final List<ScoredMix> others;
}

/// Scores every mix for Home and picks the top `homeMixCount`.
///
/// Score = cosine of the mix centre to the mean of the last few played songs
/// (0 when nothing was played), + `lateNightCalmBonus` for calm mixes from
/// `lateNightStartHour` until `lateNightEndHour` (− `lateNightEnergeticPenalty` for
/// energetic ones), − `shownYesterdayPenalty` when the mix was shown
/// yesterday. The mix that holds [row1SongId] (the song Home's first row is
/// built from) is never shown, nor a mix with fewer than `homeMinSongs` songs.
HomeMixPick pickHomeMixes({
  required List<SoundMix> mixes,
  required EmbeddingMatrix matrix,
  required List<int> lastPlayedSongIds,
  required DateTime now,
  required Set<int> shownYesterdayMixIndexes,
  required int? row1SongId,
  required MixTuning tuning,
}) {
  final listening = _recentListening(
      matrix, lastPlayedSongIds.take(tuning.recentSongsForCloseness));
  final isLateNight = tuning.isLateNight(now.hour);
  final scored = [
    for (final mix in mixes)
      ScoredMix(mix, _score(mix, listening, isLateNight,
          shownYesterdayMixIndexes.contains(mix.mixIndex), tuning)),
  ]..sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      return byScore != 0 ? byScore : a.mix.mixIndex.compareTo(b.mix.mixIndex);
    });

  final shown = <ScoredMix>[];
  final others = <ScoredMix>[];
  for (final candidate in scored) {
    final holdsRow1Song =
        row1SongId != null && candidate.mix.songIds.contains(row1SongId);
    final isTooSmall = candidate.mix.songIds.length < tuning.homeMinSongs;
    if (!holdsRow1Song && !isTooSmall && shown.length < tuning.homeMixCount) {
      shown.add(candidate);
    } else {
      others.add(candidate);
    }
  }
  return HomeMixPick(shown: shown, others: others);
}

double _score(SoundMix mix, Float32List? listening, bool isLateNight,
    bool wasShownYesterday, MixTuning tuning) {
  var score = listening == null ? 0.0 : _dot(mix.centre, listening);
  if (isLateNight) {
    score += mix.mood == MixMood.calm
        ? tuning.lateNightCalmBonus
        : -tuning.lateNightEnergeticPenalty;
  }
  if (wasShownYesterday) score -= tuning.shownYesterdayPenalty;
  return score;
}

/// Normalised mean of the songs' embeddings, or null if none has one.
Float32List? _recentListening(EmbeddingMatrix matrix, Iterable<int> songIds) {
  final sum = Float32List(matrix.dimensions);
  var count = 0;
  for (final songId in songIds) {
    if (!matrix.contains(songId)) continue;
    final row = matrix.row(matrix.rowOf(songId));
    for (var i = 0; i < sum.length; i++) {
      sum[i] += row[i];
    }
    count++;
  }
  return count == 0 ? null : normalised(sum);
}

double _dot(Float32List a, Float32List b) {
  var sum = 0.0;
  for (var i = 0; i < a.length; i++) {
    sum += a[i] * b[i];
  }
  return sum;
}
