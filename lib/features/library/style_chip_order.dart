import 'package:music_player/data/logic/labels.dart';

/// The Style chips of Filter songs with an empty search (spec §4.28), fixed when the sheet opens
/// so a chip never moves under the finger when another is picked (review R1-B06): the styles
/// picked before, then the [biggestCount] biggest of the rest by song count, ties by name.
List<String> styleChipsAtOpen({
  required List<String> allStyles,
  required Map<String, int> counts,
  required Set<String> picked,
  required int biggestCount,
}) {
  final unpicked = allStyles.where((style) => !picked.contains(style)).toList()
    ..sort((a, b) {
      final byCount = (counts[b] ?? 0).compareTo(counts[a] ?? 0);
      return byCount != 0 ? byCount : shortStyleName(a).compareTo(shortStyleName(b));
    });
  return [...picked, ...unpicked.take(biggestCount)];
}

/// The chips to show: [fixed] in its order, after any picked style it leaves out (one picked
/// from a search), so every pick can be taken off.
List<String> styleChipsShown(List<String> fixed, Set<String> picked) => [
  for (final style in picked)
    if (!fixed.contains(style)) style,
  ...fixed,
];
