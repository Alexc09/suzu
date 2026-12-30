import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../data/chords/chord_names.dart';
import '../../../data/chords/chord_timeline.dart';
import '../../../data/chords/chords_settings.dart';
import '../../../data/chords/known_progressions.dart';
import '../../../data/chords/long_song_chords.dart';
import '../../../data/chords/own_progression.dart' show isSameLoop;
import '../../../data/chords/own_progressions_repository.dart';
import '../../../data/chords/progression_finder.dart';
import '../../../data/chords/progression_marks.dart';
import '../../../data/chords/progression_numbers.dart';
import '../../../data/chords/progression_times.dart';
import '../../../data/playback/speed_pitch_controller.dart';
import '../../../data/providers.dart';
import '../../../shared/song_lists/progression_words.dart';
import '../now_playing_view_model.dart';
import 'chord_analysis_controller.dart' show ChordJob;
import 'chords_view_model.dart';
import 'playing_chord.dart';
import 'spoken_chord.dart';

final _timelineProvider = Provider.autoDispose.family<ChordTimeline?, ChordJob>(
  (ref, job) => ref.watch(
    chordTimelineProvider(job).select((view) => view is ChordsReady ? view.timeline : null),
  ),
);

final _hasNoChordsProvider = Provider.autoDispose.family<bool, ChordJob>(
  (ref, job) => ref.watch(chordTimelineProvider(job).select((view) => view is NoChordsDetected)),
);

/// Both answers for an hours-long song, without holding up the screen.
final _longSongProvider = FutureProvider.autoDispose
    .family<({List<FoundProgression> found, List<FoundProgression> outsideKey}), ChordJob>(
      (ref, job) => progressionsInBackground(
        ref.watch(_timelineProvider(job))!,
        known: ref.watch(allProgressionsProvider),
        tuning: ref.watch(tuningProvider).chordProgressions,
      ),
    );

/// How the song's steps are numbered: from the key that Song info shows, so also after the user
/// corrected it. Null without a key, and until that key is read, so that the numbers never change just
/// after they appear.
final songStepNumbersProvider = Provider.autoDispose.family<SongStepNumbers?, ChordJob>((ref, job) {
  final timeline = ref.watch(_timelineProvider(job));
  final (:isRead, :musicalKey) = ref.watch(
    nowPlayingSongProvider(job.songId).select(
      (song) => (isRead: song.hasValue || song.hasError, musicalKey: song.value?.tags?.musicalKey),
    ),
  );
  if (timeline == null || !isRead) return null;
  return SongStepNumbers.of(timeline, songKey: ChordKey.ofTag(musicalKey));
});

/// The key that the numerals of Overview › Table count from, before Pitch and capo. Null: the song has no
/// key, or the user does not want them there.
final numeralsKeyProvider = Provider.autoDispose.family<ChordKey?, int>((ref, songId) {
  final areWanted = ref.watch(
    chordsSettingsProvider.select(
      (settings) =>
          settings.isOverview &&
          settings.overview == ChordOverview.table &&
          settings.tableLabels != ChordTableLabels.chords,
    ),
  );
  if (!areWanted) return null;
  final model = ref.watch(songChordKindsProvider(songId).select((kinds) => kinds.shown));
  if (model == null) return null;
  return ref.watch(songStepNumbersProvider((songId: songId, model: model)))?.key;
});

/// How far the chords on screen are from the song's own, in semitones: up with Pitch, down with the
/// capo.
final chordsHeldByProvider = Provider.autoDispose<int>(
  (ref) =>
      ref.watch(speedPitchProvider.select((v) => v.pitchHeard.round())) -
      ref.watch(chordsSettingsProvider.select((settings) => settings.capo)),
);

/// The progressions of one model's chords, worked out once for a song and its chords. Null while
/// there are no chords, or while those of a long song are worked out.
final songProgressionsProvider = Provider.autoDispose.family<List<FoundProgression>?, ChordJob>((
  ref,
  job,
) {
  final timeline = ref.watch(_timelineProvider(job));
  if (timeline == null) return ref.watch(_hasNoChordsProvider(job)) ? const [] : null;
  final known = ref.watch(allProgressionsProvider);
  final stepNumbers = ref.watch(songStepNumbersProvider(job));
  final found = isLongTimeline(timeline)
      ? ref.watch(_longSongProvider(job)).value?.found
      : findProgressions(
          timeline,
          known: known,
          tuning: ref.watch(tuningProvider).chordProgressions,
        );
  if (found == null) return null;
  return stepNumbers == null
      ? found
      : [for (final progression in found) stepNumbers.inUsualOrder(progression, known)];
});

/// The loops of one model's chords that [songProgressionsProvider] leaves out, because not all of
/// their chords fit the key. Null while there are no chords, or while those of a long song are worked
/// out.
final progressionsOutsideKeyProvider = Provider.autoDispose
    .family<List<FoundProgression>?, ChordJob>((ref, job) {
      final timeline = ref.watch(_timelineProvider(job));
      if (timeline == null) return ref.watch(_hasNoChordsProvider(job)) ? const [] : null;
      if (isLongTimeline(timeline)) return ref.watch(_longSongProvider(job)).value?.outsideKey;
      return progressionsOutsideKey(
        timeline,
        known: ref.watch(allProgressionsProvider),
        tuning: ref.watch(tuningProvider).chordProgressions,
      );
    });

/// Which of them plays when. Null while there are no chords.
final progressionTimesProvider = Provider.autoDispose.family<ProgressionTimes?, ChordJob>((
  ref,
  job,
) {
  final timeline = ref.watch(_timelineProvider(job));
  final found = ref.watch(songProgressionsProvider(job));
  return timeline == null ? null : _timesOf(ref, timeline, found);
});

ProgressionTimes? _timesOf(Ref ref, ChordTimeline timeline, List<FoundProgression>? found) =>
    found == null
    ? null
    : ProgressionTimes.of(
        timeline,
        found,
        longestBreakBeats: ref.watch(tuningProvider).chordProgressions.longestBreakBeats,
      );

/// The one that plays now. Beside the chords it changes with the chord they show; elsewhere it follows
/// the player. Null: none, or another song plays.
final playingProgressionProvider = Provider.autoDispose.family<FoundProgression?, ChordJob>((
  ref,
  job,
) {
  final times = ref.watch(progressionTimesProvider(job));
  return times == null ? null : _nowIn(ref, job, times.at);
});

/// Where the song plays the progressions that its cards show, also the ones outside the key. Null while
/// there are no chords, or while those of a long song are worked out.
final progressionMarksProvider = Provider.autoDispose.family<ProgressionMarks?, ChordJob>((
  ref,
  job,
) {
  final timeline = ref.watch(_timelineProvider(job));
  final found = ref.watch(songProgressionsProvider(job));
  if (timeline == null || found == null) return null;
  final times = found.isNotEmpty
      ? ref.watch(progressionTimesProvider(job))
      : _timesOf(ref, timeline, ref.watch(progressionsOutsideKeyProvider(job)));
  if (times == null) return null;
  return ProgressionMarks(times, songLength: timeline.timeOfBeat(timeline.beatCount));
});

/// The place that plays now, in step with [playingProgressionProvider].
final playingPlaceProvider = Provider.autoDispose.family<PlayingPlace?, ChordJob>((ref, job) {
  final marks = ref.watch(progressionMarksProvider(job));
  return marks == null ? null : _nowIn(ref, job, marks.playingAt);
});

/// [at] where the song is now, and again each time that changes it. Null while another song plays.
T? _nowIn<T extends Object>(Ref ref, ChordJob job, T? Function(Duration position) at) {
  final (:songId, :model) = job;
  if (ref.watch(nowPlayingSongIdProvider) != songId) return null;
  final isShown = ref.watch(songChordKindsProvider(songId).select((kinds) => kinds.shown == model));
  if (isShown) {
    if (ref.watch(playingChordStartProvider(songId)) case final start?) return at(start);
  }
  return ref.watch(
    nowPlayingPlayerStateProvider.select(
      (state) => at(Duration(milliseconds: state.value?.positionMs ?? 0)),
    ),
  );
}

extension FoundProgressionWording on FoundProgression {
  /// The user made it.
  bool isOwnIn(List<KnownProgression> all) => _ownNameIn(all) != null;

  /// No list has it, for a loop that fits the key. Blues with other lengths is still in the list.
  bool isOnlyThisSongsIn(List<KnownProgression> all) =>
      isSongsOwn && !all.any((progression) => isSameLoop(progression.steps, steps));

  String? _ownNameIn(List<KnownProgression> all) =>
      all.where((progression) => progression.name == name).firstOrNull?.ownName;

  /// The user's own name for it, or the usual one. Null: it has none, or it is not sure which. [all]:
  /// [allProgressionsProvider].
  String? nameIn(AppLocalizations l10n, List<KnownProgression> all) {
    if (_ownNameIn(all) case final ownName?) return ownName;
    final words = name == null ? '' : l10n.chordProgressionName(name!);
    return words.isEmpty ? null : words;
  }

  /// "1-6-2-5 · Turnaround", or only the numbers.
  String line(AppLocalizations l10n, SongStepNumbers stepNumbers, List<KnownProgression> all) =>
      switch (nameIn(l10n, all)) {
        final name? => l10n.chordProgressionLine(numbers(stepNumbers), name),
        null => numbers(stepNumbers),
      };

  /// The key that its numbers count from when it is not the one shown for the song, else null.
  /// [heldBy]: [chordsHeldByProvider].
  ChordKey? otherKey(SongStepNumbers stepNumbers, {required int heldBy}) =>
      stepNumbers.countsFromOtherKey(this) ? stepNumbers.keyOf(this).movedBy(heldBy) : null;

  /// "1-6-2-5".
  String numbers(SongStepNumbers stepNumbers) => stepNumbers.numbersOf(this).join('-');

  /// For the screen reader: "Chord progression: 1, 6, 2, 5, Turnaround". With [otherKey]: "… (in F
  /// major)".
  String spoken(
    AppLocalizations l10n,
    SongStepNumbers stepNumbers,
    List<KnownProgression> all, {
    ChordKey? otherKey,
  }) => l10n.chordProgressionSpoken(
    withKey(
      l10n,
      spokenProgression(l10n, stepNumbers.numbersOf(this), nameIn(l10n, all)),
      otherKey,
      note: otherKey == null ? null : spokenNote(l10n, otherKey.noteName(otherKey.root!)),
    ),
  );
}

/// [progression] with "(in F major)" after it, or as it is without a [key]. [note]: how the key's first
/// note is written there, when not in letters.
String withKey(AppLocalizations l10n, String progression, ChordKey? key, {String? note}) =>
    key == null
    ? progression
    : l10n.chordProgressionInKey(
        progression,
        l10n.tagFixKeyValue(note ?? key.noteName(key.root!), key.isMinor ? 'minor' : 'major'),
      );
