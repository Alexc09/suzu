import '../database/enums.dart';
import 'labels.dart';
import 'sound_mixes.dart' show MixMood;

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
/// labels after the user's fixes (spec §0). A style under two groups is one guess, with its
/// alphabetically first label.
({List<MixGuess> styles, List<MixGuess> languages}) mixGuesses(
  List<int> songIds,
  LibraryLabels labels, {
  required int minSongs,
}) {
  final styleCounts = <String, int>{};
  final styleLabels = <String, String>{};
  final languageCounts = <String, int>{};
  for (final songId in songIds) {
    final styles = labels.stylesBySongId[songId] ?? const <String>{};
    for (final style in styles) {
      final known = styleLabels[styleIdentity(style)];
      if (known == null || style.compareTo(known) < 0) styleLabels[styleIdentity(style)] = style;
    }
    for (final style in {for (final style in styles) styleIdentity(style)}) {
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
    styles: frequent(LabelKind.style, {
      for (final MapEntry(key: style, value: count) in styleCounts.entries)
        styleLabels[style]!: count,
    }),
    languages: frequent(LabelKind.language, languageCounts),
  );
}

/// One mix's facts for [mixStyleWords].
typedef MixStyleInput = ({int mixIndex, MixMood mood, List<MixGuess> styles});

/// A style word for each mix that shares its mood with another mix, so their titles start
/// differently ("Energetic J-pop" next to "Energetic Trance" instead of "Energetic" twice). In
/// mixIndex order, each mix takes its most common style that no other mix of its mood has taken.
/// A mix alone in its mood, or with no free style, gets no word (it keeps the mood alone).
Map<int, MixGuess> mixStyleWords(Iterable<MixStyleInput> mixes) {
  final byMood = <MixMood, List<MixStyleInput>>{};
  for (final mix in mixes) {
    (byMood[mix.mood] ??= []).add(mix);
  }
  final words = <int, MixGuess>{};
  for (final sameMood in byMood.values) {
    if (sameMood.length < 2) continue;
    sameMood.sort((a, b) => a.mixIndex.compareTo(b.mixIndex));
    final taken = <String>{};
    for (final mix in sameMood) {
      final free = mix.styles
          .where((style) => !taken.contains(styleIdentity(style.label)))
          .firstOrNull;
      if (free == null) continue;
      taken.add(styleIdentity(free.label));
      words[mix.mixIndex] = free;
    }
  }
  return words;
}
