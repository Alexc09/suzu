import 'text_fold.dart';

/// How song lists sort by text (spec §6.14). The Songs tab's sort
/// (`lib/features/library/song_sort.dart`) has the same two functions; they belong here so data
/// code (smart playlists) sorts the same way.

final RegExp _leadingNonWord = RegExp(r'^[^\p{L}\p{N}]+', unicode: true);
final RegExp _digitRun = RegExp(r'\d+|\D+');

/// The text a song sorts by: accents and case folded, leading quotes and
/// brackets ignored ("'Ave Maria'" sorts under A).
String sortText(String text) {
  final folded = foldForSearch(text.trim());
  final bare = folded.replaceFirst(_leadingNonWord, '');
  return bare.isEmpty ? folded : bare;
}

/// Compares sort texts with numbers in number order ("Track 2" before
/// "Track 10").
int compareSortText(String a, String b) {
  final partsA = _digitRun.allMatches(a).map((m) => m[0]!).toList();
  final partsB = _digitRun.allMatches(b).map((m) => m[0]!).toList();
  for (var i = 0; i < partsA.length && i < partsB.length; i++) {
    final pa = partsA[i];
    final pb = partsB[i];
    final na = int.tryParse(pa);
    final nb = int.tryParse(pb);
    final byPart = (na != null && nb != null) ? na.compareTo(nb) : pa.compareTo(pb);
    if (byPart != 0) return byPart;
  }
  return partsA.length.compareTo(partsB.length);
}
