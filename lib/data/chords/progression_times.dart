import 'chord_timeline.dart';
import 'progression_finder.dart';

/// Which progression a song plays at each moment.
class ProgressionTimes {
  ProgressionTimes._(this._times);

  /// [found] in [timeline]. Other chords for up to [longestBreakBeats] keep the progression before
  /// them, at the start of the song the one after them; in a longer part with other chords there is
  /// none. A phrase shows only while one of its rounds plays, since other chords always come between.
  factory ProgressionTimes.of(
    ChordTimeline timeline,
    List<FoundProgression> found, {
    required double longestBreakBeats,
  }) {
    bool isShort(FoundProgression progression, Duration start, Duration end) =>
        !progression.isPhrase && timeline.beatAt(end) - timeline.beatAt(start) <= longestBreakBeats;

    final times = [
      for (final progression in found)
        for (final (:start, :end) in progression.stretches)
          (start: start, end: end, progression: progression),
    ]..sort((a, b) => a.start.compareTo(b.start));
    final songEnd = timeline.timeOfBeat(timeline.beatCount);
    return ProgressionTimes._([
      for (final (index, (:start, :end, :progression)) in times.indexed)
        (
          start: index == 0 && isShort(progression, Duration.zero, start) ? Duration.zero : start,
          end: switch (index + 1 < times.length ? times[index + 1].start : songEnd) {
            final next when isShort(progression, end, next) => next,
            _ => end,
          },
          progression: progression,
        ),
    ]);
  }

  /// In order, without overlaps.
  final List<({Duration start, Duration end, FoundProgression progression})> _times;

  FoundProgression? at(Duration position) {
    for (final (:start, :end, :progression) in _times) {
      if (position >= start && position < end) return progression;
    }
    return null;
  }

  /// The one playing at [position]; in a part without one, the last one before it, at the start of the
  /// song the first one after it. Null only for a song without progressions.
  FoundProgression? nearest(Duration position) {
    var latest = _times.firstOrNull?.progression;
    for (final (:start, end: _, :progression) in _times) {
      if (position < start) break;
      latest = progression;
    }
    return latest;
  }
}
