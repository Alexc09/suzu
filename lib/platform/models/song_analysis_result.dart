import 'package:flutter/foundation.dart';

/// One style guess: a Discogs-400 label (`Group---Style`) and its score 0–1.
@immutable
class AnalysedStyle {
  const AnalysedStyle(this.label, this.score);

  final String label;
  final double score;

  @override
  bool operator ==(Object other) =>
      other is AnalysedStyle && other.label == label && other.score == score;

  @override
  int get hashCode => Object.hash(label, score);

  @override
  String toString() => 'AnalysedStyle($label, $score)';
}

/// Where the time for one analysed song went, and what was analysed.
@immutable
class AnalysisTimings {
  const AnalysisTimings({
    required this.sampleRate,
    required this.audioDuration,
    required this.patchCount,
    required this.modelLoad,
    required this.decode,
    required this.resampleAndMel,
    required this.effnet,
    required this.heads,
  });

  /// The file's own sample rate.
  final int sampleRate;
  final Duration audioDuration;

  /// EffNet windows (about 2 s each, overlapping).
  final int patchCount;

  /// Zero when the models were already loaded.
  final Duration modelLoad;
  final Duration decode;
  final Duration resampleAndMel;
  final Duration effnet;
  final Duration heads;

  Duration get total => modelLoad + decode + resampleAndMel + effnet + heads;
}

/// One song's AI tags made on the phone: the same values the computer's
/// tagger saves (docs/saved-tags-format.md), with the same names as the
/// `song_analysis` columns. Language, BPM and key come separately ([SongExtras]).
@immutable
class SongAnalysisResult {
  const SongAnalysisResult({
    required this.embeddingBytes,
    required this.styles,
    required this.hasVocals,
    required this.voiceProbability,
    required this.danceability,
    required this.moodHappy,
    required this.moodSad,
    required this.moodRelaxed,
    required this.moodAggressive,
    required this.party,
    required this.acoustic,
    required this.electronic,
    required this.instrumentScores,
    required this.timings,
  });

  /// 1,280 little-endian float32 values, as stored in the database.
  final Uint8List embeddingBytes;

  /// The 3 best style guesses, best first.
  final List<AnalysedStyle> styles;
  final bool hasVocals;

  /// Probability of singing, 0–1.
  final double voiceProbability;
  final double danceability;
  final double moodHappy;
  final double moodSad;
  final double moodRelaxed;
  final double moodAggressive;

  /// Sound scores, 0–1.
  final double party;
  final double acoustic;
  final double electronic;

  /// All 40 Jamendo instrument scores by label (`piano` → 0.97).
  final Map<String, double> instrumentScores;
  final AnalysisTimings timings;

  /// Every embedding value and score is a finite number (no NaN or infinity),
  /// so the tags can be saved and the embedding compared.
  bool get hasOnlyFiniteValues {
    final embedding = ByteData.sublistView(embeddingBytes);
    for (var i = 0; i + 4 <= embedding.lengthInBytes; i += 4) {
      if (!embedding.getFloat32(i, Endian.little).isFinite) return false;
    }
    return [
      for (final style in styles) style.score,
      voiceProbability,
      danceability,
      moodHappy,
      moodSad,
      moodRelaxed,
      moodAggressive,
      party,
      acoustic,
      electronic,
      ...instrumentScores.values,
    ].every((value) => value.isFinite);
  }
}
