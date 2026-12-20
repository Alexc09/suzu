import 'chord_timeline.dart';
import 'progression_finder.dart';

/// Which progression a song plays at each moment.
class ProgressionTimes {
  ProgressionTimes._(this._times);

  /// [found] in [timeline]. Other chords for up to [longestBreakBeats] keep the progression before
  /// them, at the start of the song the one after them; in a longer part with other chords there is
  /// none.
  factory ProgressionTimes.of(
    ChordTimeline timeline,
    List<FoundProgression> found, {
    required double longestBreakBeats,
  }) {
    bool isShort(Duration start, Duration end) =>
        timeline.beatAt(end) - timeline.beatAt(start) <= longestBreakBeats;

    final times = [
      for (final progression in found)
        for (final (:start, :end) in progression.stretches)
          (start: start, end: end, progression: progression),
    ]..sort((a, b) => a.start.compareTo(b.start));
    final songEnd = timeline.timeOfBeat(timeline.beatCount);
    return ProgressionTimes._([
      for (final (index, (:start, :end, :progression)) in times.indexed)
        (
          start: index == 0 && isShort(Duration.zero, start) ? Duration.zero : start,
          end: switch (index + 1 < times.length ? times[index + 1].start : songEnd) {
            final next when isShort(end, next) => next,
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
}
