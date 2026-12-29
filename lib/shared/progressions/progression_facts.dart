import '../../core/l10n/app_localizations.dart';
import '../../data/chords/known_progressions.dart';

/// What the page "Chord progressions" shows of the progressions Suzu knows.
typedef KnownProgressionLists = ({
  /// Those with a usual name, by group. Each name once, as its first entry in the file has it.
  Map<ProgressionGroup, List<KnownProgression>> named,

  /// Common loops that have none.
  List<KnownProgression> loops,
});

KnownProgressionLists progressionListsOf(List<KnownProgression> known) {
  final shownIds = <String>{};
  final named = <ProgressionGroup, List<KnownProgression>>{};
  final loops = <KnownProgression>[];
  for (final progression in known) {
    final group = progression.group;
    if (group == null || !shownIds.add(progression.name)) continue;
    (progression.hasUsualName ? named.putIfAbsent(group, () => []) : loops).add(progression);
  }
  return (named: named, loops: loops);
}

/// What tells [progression] from another one with the same numbers; null when none has them.
String? progressionDifference(AppLocalizations l10n, KnownProgression progression) =>
    switch (progression.name) {
      'andalusian' => l10n.progressionsPageEndsMajor,
      'lament' => l10n.progressionsPageEndsMinor,
      'loop-1-3-6m-4' => l10n.progressionsPageMajorThree,
      'loop-1-3m-6m-4' => l10n.progressionsPageMinorThree,
      'twelveBarBlues' || 'sixteenBarBlues' => _barsText(l10n, progression.bars),
      _ => null,
    };

String? _barsText(AppLocalizations l10n, List<int>? bars) => bars == null
    ? null
    : l10n.progressionsPageBars(bars.take(bars.length - 1).join(', '), bars.last);
