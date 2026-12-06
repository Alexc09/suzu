import '../database/enums.dart' show LabelKind;
import 'labels.dart' show labelDisplayName;

/// The style most of the last played songs share ("K-pop" in "your last K-pop songs"), or null
/// when no style covers more than half of them. [recentSongIds] are the last songs the mixes were
/// picked from; songs without a style (not analysed yet) do not count. Each song counts once per
/// short style name. When several names qualify, the one with most songs wins.
String? recentStyleName(List<int> recentSongIds, Map<int, Set<String>> stylesBySongId) {
  final counts = <String, int>{};
  var taggedCount = 0;
  for (final id in recentSongIds) {
    final styles = stylesBySongId[id];
    if (styles == null || styles.isEmpty) continue;
    taggedCount++;
    for (final name in {for (final s in styles) labelDisplayName(LabelKind.style, s)}) {
      counts[name] = (counts[name] ?? 0) + 1;
    }
  }
  // Most songs first; a tie goes to the name first in alphabetical order, so the line is stable.
  final ranked = counts.entries.toList()
    ..sort((a, b) => b.value != a.value ? b.value - a.value : a.key.compareTo(b.key));
  final top = ranked.firstOrNull;
  return top != null && top.value * 2 > taggedCount ? top.key : null;
}
