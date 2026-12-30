import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import '../../../data/chords/chord_names.dart' show ChordKey;
import '../../../data/chords/chord_quality.dart' show pitchClass;
import '../../../data/chords/chords_settings.dart';
import '../../../data/chords/known_progressions.dart' show ProgressionStep;
import '../../../data/chords/own_progression.dart' show isSameLoop;
import '../../../data/chords/progression_finder.dart';
import '../../../data/chords/progression_steps.dart' show firstNoteOf;
import 'chord_analysis_controller.dart' show ChordJob;
import 'chords_view_model.dart';
import 'song_progressions.dart';

/// A progression of a song and the chords it was detected in. [isOnlyThere]: the song has chords of the
/// other model too, and those don't have it.
typedef DetectedProgression = ({FoundProgression progression, ChordJob job, bool isOnlyThere});

/// What the chords of a song repeat. [isOutsideKey]: only loops that don't fit the key.
typedef SongDetection = ({List<DetectedProgression> progressions, bool isOutsideKey});

/// The progressions of both the fast and the detailed chords (user, 2026-12-31): the ones on screen
/// first, then what only the other ones have. One that both have is there once. The library counts a
/// song the same way (`ProgressionQueries`). Null until the chords on screen are worked through.
final songDetectionProvider = Provider.autoDispose.family<SongDetection?, int>((ref, songId) {
  final inKey = _detectedBy(ref, songId, songProgressionsProvider.call);
  if (inKey == null || inKey.isNotEmpty) {
    return inKey == null ? null : (progressions: inKey, isOutsideKey: false);
  }
  final outsideKey = _detectedBy(ref, songId, progressionsOutsideKeyProvider.call);
  return outsideKey == null ? null : (progressions: outsideKey, isOutsideKey: true);
});

/// The chords whose progressions show under the seek bar: the ones on screen, or the other ones when
/// only those have any.
final progressionLineJobProvider = Provider.autoDispose.family<ChordJob?, int>((ref, songId) {
  final (:shown, :other) = ref.watch(songChordKindsProvider(songId));
  if (shown == null) return null;
  bool hasSome(ChordJob job) =>
      ref.watch(songProgressionsProvider(job).select((found) => found?.isNotEmpty ?? false));
  final onScreen = (songId: songId, model: shown);
  if (other == null || hasSome(onScreen)) return onScreen;
  final rest = (songId: songId, model: other);
  return hasSome(rest) ? rest : onScreen;
});

/// The key that the numerals of Overview › Table count from, before Pitch and capo: the one of the numbers
/// in the line under the seek bar, which names it when it is not the song's. All progressions of a song
/// count from the same key. Null: the song has no key, the user does not want numerals there, or the
/// progressions of a long song are still worked out.
final numeralsKeyProvider = Provider.autoDispose.family<ChordKey?, int>((ref, songId) {
  final areWanted = ref.watch(
    chordsSettingsProvider.select(
      (settings) =>
          settings.isOverview &&
          settings.overview == ChordOverview.table &&
          settings.tableLabels != ChordTableLabels.chords,
    ),
  );
  final shown = ref.watch(songChordKindsProvider(songId).select((kinds) => kinds.shown));
  if (!areWanted || shown == null) return null;
  if (ref.watch(songProgressionsProvider((songId: songId, model: shown))) == null) return null;
  final job = ref.watch(progressionLineJobProvider(songId))!;
  final stepNumbers = ref.watch(songStepNumbersProvider(job));
  final progression = ref.watch(songProgressionsProvider(job))?.firstOrNull;
  return progression == null ? stepNumbers?.key : stepNumbers?.keyOf(progression);
});

List<DetectedProgression>? _detectedBy(
  Ref ref,
  int songId,
  ProviderListenable<List<FoundProgression>?> Function(ChordJob job) foundIn,
) {
  final (:shown, :other) = ref.watch(songChordKindsProvider(songId));
  if (shown == null) return null;
  final onScreen = (songId: songId, model: shown);
  final found = ref.watch(foundIn(onScreen));
  if (found == null) return null;
  final rest = other == null ? null : (songId: songId, model: other);
  // Null: no other chords, or those of a long song are still worked out.
  final foundInRest = rest == null ? null : ref.watch(foundIn(rest));
  bool isSame(FoundProgression a, FoundProgression b) =>
      a.ids.any(b.ids.contains) ||
      isSameLoop(_chordsOf(ref, onScreen, a), _chordsOf(ref, rest!, b));
  return [
    for (final progression in found)
      (
        progression: progression,
        job: onScreen,
        isOnlyThere: foundInRest?.none((other) => isSame(progression, other)) ?? false,
      ),
    if (rest != null && foundInRest != null)
      for (final progression in foundInRest)
        if (found.none((shown) => isSame(shown, progression)))
          (progression: progression, job: rest, isOnlyThere: true),
  ];
}

/// The steps by their notes: the key found with the chords may differ between the models.
List<ProgressionStep> _chordsOf(Ref ref, ChordJob job, FoundProgression progression) {
  final view = ref.watch(chordTimelineProvider(job));
  final first = view is ChordsReady ? firstNoteOf(view.timeline) ?? 0 : 0;
  return [
    for (final (:semitones, :isMinor) in progression.steps)
      (semitones: pitchClass(first + semitones), isMinor: isMinor),
  ];
}
