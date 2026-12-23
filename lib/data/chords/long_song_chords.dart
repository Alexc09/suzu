import 'dart:isolate';

import '../../platform/models.dart' show ChordModel, SongChords;
import '../config/tuning.dart';
import 'chord_timeline.dart';
import 'known_progressions.dart';
import 'progression_finder.dart';
import 'song_chords_codec.dart';

/// The chords of an hours-long mix take seconds to lay out and search, so that work runs in a background
/// isolate and the screen keeps moving. Each closure is in its own function, so the isolate gets only
/// these values.

/// Up to here the work takes a moment and is done at once, so nothing on screen waits for it.
const Duration _longestAtOnce = Duration(minutes: 10);

/// Longer than the saved chords of any song of [_longestAtOnce].
const int _longestTextAtOnce = 100000;

/// The chords' own end counts too: a [songLength] of zero is not known.
bool isLongSong(SongChords chords, Duration songLength) =>
    songLength > _longestAtOnce ||
    (songLength <= Duration.zero &&
        (chords.chords.lastOrNull?.end ?? Duration.zero) > _longestAtOnce);

bool isLongTimeline(ChordTimeline timeline) =>
    timeline.timeOfBeat(timeline.beatCount) > _longestAtOnce;

/// [ChordTimeline.of].
Future<ChordTimeline?> timelineInBackground(SongChords chords, Duration songLength) =>
    Isolate.run(() => ChordTimeline.of(chords, songLength));

/// [findProgressions], and [progressionsOutsideKey] when there are none.
Future<({List<FoundProgression> found, List<FoundProgression> outsideKey})>
progressionsInBackground(
  ChordTimeline timeline, {
  required List<KnownProgression> known,
  required ChordProgressionTuning tuning,
}) => Isolate.run(() {
  final found = findProgressions(timeline, known: known, tuning: tuning);
  return (
    found: found,
    outsideKey: found.isEmpty
        ? progressionsOutsideKey(timeline, known: known, tuning: tuning)
        : const <FoundProgression>[],
  );
});

/// [songChordsToJsonText], in the background when [chords] are many.
Future<String> savedTextOf(SongChords chords) async => isLongSong(chords, Duration.zero)
    ? await Isolate.run(() => songChordsToJsonText(chords))
    : songChordsToJsonText(chords);

/// [songChordsFromJsonText], in the background when [text] is long.
Future<SongChords?> chordsOfSavedText(String text, ChordModel model) async =>
    text.length > _longestTextAtOnce
    ? await Isolate.run(() => songChordsFromJsonText(text, model))
    : songChordsFromJsonText(text, model);
