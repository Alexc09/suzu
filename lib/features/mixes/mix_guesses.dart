import '../../data/database/enums.dart';
import '../../data/logic/labels.dart';

/// A label that covers many songs of a mix, with how many.
class MixGuess {
  const MixGuess(this.kind, this.label, this.songCount);
  final LabelKind kind;

  /// Style label ("Pop---K-pop") or language code ("ja").
  final String label;
  final int songCount;

  String get displayName => labelDisplayName(kind, label);

  @override
  bool operator ==(Object other) =>
      other is MixGuess &&
      other.kind == kind &&
      other.label == label &&
      other.songCount == songCount;

  @override
  int get hashCode => Object.hash(kind, label, songCount);
}

/// The styles and languages that cover at least [minSongs] of [songIds] (tuning.json
/// `mixes.guessMinSongs`, spec §6.13 "Mix guesses"), most songs first (ties by label). Uses the
/// labels after the user's fixes (spec §0).
({List<MixGuess> styles, List<MixGuess> languages}) mixGuesses(
  List<int> songIds,
  LibraryLabels labels, {
  required int minSongs,
}) {
  final styleCounts = <String, int>{};
  final languageCounts = <String, int>{};
  for (final songId in songIds) {
    for (final style in labels.stylesBySongId[songId] ?? const <String>{}) {
      styleCounts[style] = (styleCounts[style] ?? 0) + 1;
    }
    final language = labels.languageBySongId[songId];
    if (language != null) {
      languageCounts[language] = (languageCounts[language] ?? 0) + 1;
    }
  }
  List<MixGuess> frequent(LabelKind kind, Map<String, int> counts) =>
      [
        for (final MapEntry(key: label, value: count) in counts.entries)
          if (count >= minSongs) MixGuess(kind, label, count),
      ]..sort((a, b) {
        final byCount = b.songCount.compareTo(a.songCount);
        return byCount != 0 ? byCount : a.label.compareTo(b.label);
      });
  return (
    styles: frequent(LabelKind.style, styleCounts),
    languages: frequent(LabelKind.language, languageCounts),
  );
}
