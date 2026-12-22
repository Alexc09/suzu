import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../data/chords/chord_timeline.dart';
import '../../../data/chords/progression_finder.dart';
import '../../../data/chords/progression_times.dart';
import '../../../data/providers.dart';
import '../../../shared/song_lists/progression_words.dart';
import 'chords_view_model.dart';

final _shownTimelineProvider = Provider.autoDispose.family<ChordTimeline?, int>(
  (ref, songId) => ref.watch(
    chordsViewProvider(songId).select((view) => view is ChordsReady ? view.timeline : null),
  ),
);

/// The progressions of the chords on screen, worked out once for a song and its chords. Null while
/// there are no chords.
final songProgressionsProvider = Provider.autoDispose.family<List<FoundProgression>?, int>((
  ref,
  songId,
) {
  final timeline = ref.watch(_shownTimelineProvider(songId));
  if (timeline == null) return null;
  return findProgressions(
    timeline,
    known: ref.watch(knownProgressionsProvider),
    tuning: ref.watch(tuningProvider).chordProgressions,
  );
});

/// Whether the chords on screen repeat, but don't all fit the key, so that
/// [songProgressionsProvider] leaves them out.
final repeatsOnlyOutsideKeyProvider = Provider.autoDispose.family<bool, int>((ref, songId) {
  final timeline = ref.watch(_shownTimelineProvider(songId));
  return timeline != null &&
      repeatsOnlyOutsideKey(
        timeline,
        known: ref.watch(knownProgressionsProvider),
        tuning: ref.watch(tuningProvider).chordProgressions,
      );
});

/// Which of them plays when. Null while there are no chords.
final progressionTimesProvider = Provider.autoDispose.family<ProgressionTimes?, int>((ref, songId) {
  final timeline = ref.watch(_shownTimelineProvider(songId));
  final found = ref.watch(songProgressionsProvider(songId));
  if (timeline == null || found == null) return null;
  return ProgressionTimes.of(
    timeline,
    found,
    longestBreakBeats: ref.watch(tuningProvider).chordProgressions.longestBreakBeats,
  );
});

extension FoundProgressionWording on FoundProgression {
  /// Null: the progression has no usual name, or it is not sure.
  String? nameIn(AppLocalizations l10n) {
    final words = name == null ? '' : l10n.chordProgressionName(name!);
    return words.isEmpty ? null : words;
  }

  /// "1-6-2-5 · Turnaround", or only the numbers.
  String line(AppLocalizations l10n) => switch (nameIn(l10n)) {
    final name? => l10n.chordProgressionLine(numbers, name),
    null => numbers,
  };

  /// For the screen reader: "Chord progression: 1, 6, 2, 5, Turnaround".
  String spoken(AppLocalizations l10n) => l10n.chordProgressionSpoken(
    spokenProgression(l10n, [for (final step in steps) step.semitones], nameIn(l10n)),
  );
}
