import '../../core/l10n/app_localizations.dart';
import '../../data/chords/known_progressions.dart';
import '../../data/logic/text_fold.dart' show foldForSearch;

/// What the page "Chord progressions" shows of the progressions Suzu knows.
typedef KnownProgressionLists = ({
  /// Those with a usual name, by group. Each name once, as its first entry in the file has it.
  Map<ProgressionGroup, List<KnownProgression>> named,

  /// Common loops that have none.
  List<KnownProgression> loops,
});

/// All of [known], or only what belongs to one of the [picked] genres. Each stands once: in its main
/// group, or in the first picked one it belongs to when the main one is not picked.
KnownProgressionLists progressionListsOf(
  List<KnownProgression> known, {
  Set<ProgressionGroup> picked = const {},
}) {
  final seenIds = <String>{};
  final named = <ProgressionGroup, List<KnownProgression>>{};
  final loops = <KnownProgression>[];
  for (final progression in known) {
    if (progression.isOwn || !seenIds.add(progression.name)) continue;
    final group = _shownGroupOf(progression, picked);
    if (group == null) continue;
    (progression.hasUsualName ? named.putIfAbsent(group, () => []) : loops).add(progression);
  }
  return (named: named, loops: loops);
}

ProgressionGroup? _shownGroupOf(KnownProgression progression, Set<ProgressionGroup> picked) =>
    picked.isEmpty || picked.contains(progression.group)
    ? progression.group
    : ProgressionGroup.values
          .where((group) => picked.contains(group) && progression.alsoIn.contains(group))
          .firstOrNull;

/// The order inside every group of the page: most songs first, then A to Z by [nameOf], the words on
/// screen (the numbers of a loop without a name).
List<T> sortedBySongs<T>(
  Iterable<T> progressions, {
  required String Function(T progression) idOf,
  required String Function(T progression) nameOf,
  required Map<String, int> songCounts,
}) {
  final keyed = [
    for (final progression in progressions)
      (
        progression: progression,
        id: idOf(progression),
        songCount: songCounts[idOf(progression)] ?? 0,
        name: _alphabetKey(nameOf(progression)),
      ),
  ];
  keyed.sort((a, b) {
    final byCount = b.songCount.compareTo(a.songCount);
    if (byCount != 0) return byCount;
    final byName = a.name.compareTo(b.name);
    return byName != 0 ? byName : a.id.compareTo(b.id);
  });
  return [for (final entry in keyed) entry.progression];
}

/// "Äolisch" stands under A, and "8-bar blues" before "12-bar blues".
String _alphabetKey(String name) => foldForSearch(
  name,
).replaceAllMapped(_number, (match) => match[0]!.padLeft(_longestNumber, '0'));

final RegExp _number = RegExp(r'\d+');
const int _longestNumber = 4;

/// What tells [progression] from another one with the same numbers; null when none has them.
String? progressionDifference(AppLocalizations l10n, KnownProgression progression) =>
    switch (progression.name) {
      'andalusian' || 'marioCadence' => l10n.progressionsPageEndsMajor,
      'lament' || 'loop-4-5-6m' => l10n.progressionsPageEndsMinor,
      'ragtime' || 'loop-1-3-6m-4' => l10n.progressionsPageMajorThree,
      'loop-1-3m-6m-4' => l10n.progressionsPageMinorThree,
      'twelveBarBlues' || 'sixteenBarBlues' => _barsText(l10n, progression.bars),
      _ => null,
    };

String? _barsText(AppLocalizations l10n, List<int>? bars) => bars == null
    ? null
    : l10n.progressionsPageBars(bars.take(bars.length - 1).join(', '), bars.last);
