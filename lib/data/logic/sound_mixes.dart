import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import '../config/tuning.dart';
import 'kmeans.dart';
import 'similarity.dart';
import 'song_facts.dart';

/// What sound mixes need to know about a song besides its embedding.
class MixSongInfo {
  const MixSongInfo({
    required this.songId,
    required this.fileName,
    required this.durationMs,
    required this.danceability,
    required this.moodHappy,
    required this.moodRelaxed,
    required this.moodAggressive,
  });

  final int songId;
  final String fileName;
  final int durationMs;
  final double danceability;
  final double moodHappy;
  final double moodRelaxed;
  final double moodAggressive;

  /// (danceability + happy + aggressive)/3 − relaxed/3. BPM is left out on
  /// purpose: most fast songs in the test library are also relaxed
  /// (plans/app-features.md, "How Home picks its AI rows").
  double get energy => songEnergy(
      danceability: danceability,
      moodHappy: moodHappy,
      moodAggressive: moodAggressive,
      moodRelaxed: moodRelaxed);
}

enum MixMood { calm, energetic }

class SoundMix {
  const SoundMix({
    required this.mixIndex,
    required this.songIds,
    required this.centre,
    required this.energyMean,
    required this.mood,
    required this.exampleSongIds,
  });

  /// The k-means group number; stable while the songs and the seed stay
  /// the same.
  final int mixIndex;

  /// Most central song first.
  final List<int> songIds;

  /// Normalised centre embedding.
  final Float32List centre;
  final double energyMean;
  final MixMood mood;

  /// Songs that name and illustrate the mix, most central first.
  final List<int> exampleSongIds;
}

/// Splits the library into sound mixes (k-means on [matrix]) and describes
/// each one. Every song in [matrix] needs an entry in [infoBySongId].
List<SoundMix> buildSoundMixes({
  required EmbeddingMatrix matrix,
  required Map<int, MixSongInfo> infoBySongId,
  required MixTuning tuning,
}) {
  final groupCount = min(tuning.mixCount, matrix.songCount);
  if (groupCount == 0) return const [];
  final grouping = kMeans(matrix,
      groupCount: groupCount,
      iterations: tuning.iterations,
      random: Random(tuning.randomSeed));
  return [
    for (var group = 0; group < groupCount; group++)
      _describeMix(matrix, infoBySongId, tuning, group,
          grouping.centres[group], [
        for (var row = 0; row < matrix.songCount; row++)
          if (grouping.groupOfRow[row] == group) row,
      ]),
  ];
}

/// [buildSoundMixes] in a background isolate.
Future<List<SoundMix>> buildSoundMixesInBackground({
  required EmbeddingMatrix matrix,
  required Map<int, MixSongInfo> infoBySongId,
  required MixTuning tuning,
}) =>
    Isolate.run(() => buildSoundMixes(
        matrix: matrix, infoBySongId: infoBySongId, tuning: tuning));

SoundMix _describeMix(
  EmbeddingMatrix matrix,
  Map<int, MixSongInfo> infoBySongId,
  MixTuning tuning,
  int group,
  Float32List centre,
  List<int> memberRows,
) {
  final closeness = matrix.similaritiesTo(centre);
  final rowsByCloseness = [...memberRows]..sort((a, b) {
      final byCloseness = closeness[b].compareTo(closeness[a]);
      return byCloseness != 0 ? byCloseness : a.compareTo(b);
    });
  final infos = [
    for (final row in rowsByCloseness) _infoFor(infoBySongId, matrix, row),
  ];
  final energyMean = infos.isEmpty
      ? 0.0
      : infos.map((i) => i.energy).reduce((a, b) => a + b) / infos.length;

  final exampleRows = <int>[];
  for (final row in rowsByCloseness) {
    if (exampleRows.length == tuning.exampleSongCount) break;
    final info = _infoFor(infoBySongId, matrix, row);
    final tooAlike = exampleRows.any(
        (chosen) => matrix.dotRows(row, chosen) >= tuning.duplicateSimilarity);
    if (!_isUnfitExample(info, tuning) && !tooAlike) exampleRows.add(row);
  }

  return SoundMix(
    mixIndex: group,
    songIds: [for (final row in rowsByCloseness) matrix.songIds[row]],
    centre: centre,
    energyMean: energyMean,
    mood: energyMean < tuning.calmEnergyBelow ? MixMood.calm : MixMood.energetic,
    exampleSongIds: [for (final row in exampleRows) matrix.songIds[row]],
  );
}

MixSongInfo _infoFor(
    Map<int, MixSongInfo> infoBySongId, EmbeddingMatrix matrix, int row) {
  final songId = matrix.songIds[row];
  final info = infoBySongId[songId];
  if (info == null) {
    throw ArgumentError('Song $songId has an embedding but no mix info.');
  }
  return info;
}

/// Medleys and very long files make poor examples: they mix many sounds.
bool _isUnfitExample(MixSongInfo info, MixTuning tuning) {
  final lowerName = info.fileName.toLowerCase();
  final isMedley =
      tuning.medleyWords.any((word) => lowerName.contains(word.toLowerCase()));
  const msPerSecond = 1000;
  return isMedley || info.durationMs > tuning.maxExampleSeconds * msPerSecond;
}
