import 'package:flutter/foundation.dart';

/// Why "Shuffle by similarity" can't be picked (design 2026-12-05).
enum SimilarityBlock {
  /// The AI features switch is off.
  aiOff,

  /// No song in the library has AI tags yet.
  noSongsAnalysed,

  /// None of the songs the shuffle covers has AI tags.
  noneOfTheseAnalysed,
}

/// Whether "Shuffle by similarity" can run on a list of [songCount] songs, [analysedCount] of
/// which have AI tags. Songs without tags play after the others, in random order.
@immutable
class SimilarityCheck {
  const SimilarityCheck({
    required this.isAiOn,
    required this.libraryAnalysedCount,
    required this.analysedCount,
    required this.songCount,
    this.isAnalysing = false,
  });

  final bool isAiOn;

  /// Songs in the whole library with AI tags.
  final int libraryAnalysedCount;

  /// Songs of the list with AI tags.
  final int analysedCount;
  final int songCount;

  /// The phone is analysing songs now (or waits for charging to go on), so tags are on the way.
  final bool isAnalysing;

  /// Null when "Shuffle by similarity" can run.
  SimilarityBlock? get block {
    if (!isAiOn) return SimilarityBlock.aiOff;
    if (libraryAnalysedCount == 0) return SimilarityBlock.noSongsAnalysed;
    if (analysedCount == 0) return SimilarityBlock.noneOfTheseAnalysed;
    return null;
  }

  bool get isAvailable => block == null;

  /// Only some of the songs are analysed: the sheet says the rest play after them.
  bool get isPartial => isAvailable && analysedCount < songCount;

  @override
  bool operator ==(Object other) =>
      other is SimilarityCheck &&
      other.isAiOn == isAiOn &&
      other.libraryAnalysedCount == libraryAnalysedCount &&
      other.analysedCount == analysedCount &&
      other.songCount == songCount &&
      other.isAnalysing == isAnalysing;

  @override
  int get hashCode =>
      Object.hash(isAiOn, libraryAnalysedCount, analysedCount, songCount, isAnalysing);
}
