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
  const HomeMixPick({
    required this.shown,
    required this.others,
    this.hidden = const [],
  });

  /// The mixes the user hid from Home, in the order they were hidden.
  final List<ScoredMix> hidden;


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
/// built from) is never shown. A mix with fewer than `minSongs` songs is in none of the lists.
///
/// The place of a mix in [hiddenMixIndexes] goes to the best mix that is not hidden: first those
/// Home would pick at the other time of day (late night or not), then the rest by score.
HomeMixPick pickHomeMixes({
  required List<SoundMix> mixes,
  required EmbeddingMatrix matrix,
  required List<int> lastPlayedSongIds,
  required DateTime now,
  required Set<int> shownYesterdayMixIndexes,
  required int? row1SongId,
  required MixTuning tuning,
  Iterable<int> hiddenMixIndexes = const [],
}) {
  final listening = _recentListening(
      matrix, lastPlayedSongIds.take(tuning.recentSongsForCloseness));
  final isLateNight = tuning.isLateNight(now.hour);
  List<ScoredMix> ranked({required bool isLateNight}) => [
    for (final mix in mixes)
      if (mix.songIds.length >= tuning.minSongs)
        ScoredMix(mix, _score(mix, listening, isLateNight,
          shownYesterdayMixIndexes.contains(mix.mixIndex), tuning)),
  ]..sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      return byScore != 0 ? byScore : a.mix.mixIndex.compareTo(b.mix.mixIndex);
    });

  bool canShow(ScoredMix candidate) =>
      row1SongId == null || !candidate.mix.songIds.contains(row1SongId);

  final scored = ranked(isLateNight: isLateNight);
  final byIndex = {for (final candidate in scored) candidate.mix.mixIndex: candidate};
  final hidden = hiddenMixIndexes.toSet();
  final picks = scored.where(canShow).take(tuning.homeMixCount).toList();
  final otherTimePicks = ranked(isLateNight: !isLateNight).where(canShow).take(tuning.homeMixCount);
  final spares = <int>{
    for (final candidate in otherTimePicks) candidate.mix.mixIndex,
    for (final candidate in scored.where(canShow)) candidate.mix.mixIndex,
  }.where((index) => !hidden.contains(index) && !picks.contains(byIndex[index])).iterator;
  final shown = [
    for (final pick in picks)
      if (!hidden.contains(pick.mix.mixIndex))
        pick
      else if (spares.moveNext())
        byIndex[spares.current]!,
  ];
  return HomeMixPick(
    shown: shown,
    others: [
      for (final candidate in scored)
        if (!shown.contains(candidate) && !hidden.contains(candidate.mix.mixIndex)) candidate,
    ],
    hidden: [for (final index in hidden) ?byIndex[index]],
  );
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
