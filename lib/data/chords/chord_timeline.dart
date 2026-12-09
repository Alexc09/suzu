import 'dart:math';

import '../../platform/models.dart' show SongChord, SongChords;
import 'chord_names.dart';
import 'chord_quality.dart';

/// One chord (or a part without one) at its real time, which can be between two beats.
class TimelineChord {
  const TimelineChord({
    required this.chord,
    required this.startBeat,
    required this.endBeat,
    required this.firstBox,
    required this.boxCount,
  });

  final SongChord chord;

  /// Where it really starts and ends, in beats: 2.5 is half-way through the third beat.
  final double startBeat;
  final double endBeat;

  /// Only for the style Table, which has one box for each beat: the boxes from the beat nearest to
  /// the start. 0 boxes when the chords beside it take them.
  final int firstBox;
  final int boxCount;

  double get beats => endBeat - startBeat;

  /// For words such as "4 beats"; a short chord still has one.
  int get wholeBeats => max(1, beats.round());
  int get endBox => firstBox + boxCount;
  bool get isNoChord => chord.rootPitchClass == null;
}

/// A song's chords in order with its beats, whatever the analysis gave: no holes, no overlaps, from the
/// start to the end of the song, the same chord never twice in a row.
class ChordTimeline {
  ChordTimeline._(this.items, this._beatTimes, this.key);

  /// Null when there is no chord at all ("No chords detected"). A [length] of zero is unknown: the
  /// song then ends with its last chord.
  static ChordTimeline? of(SongChords song, Duration length) {
    final songLength = length > Duration.zero
        ? length
        : song.chords.fold(Duration.zero, (end, chord) => chord.end > end ? chord.end : end);
    final chords = [
      for (final chord in song.chords)
        if (chord.rootPitchClass != null &&
            chord.end > chord.start &&
            chord.end > Duration.zero &&
            chord.start < songLength)
          chord,
    ]..sort((a, b) => a.start.compareTo(b.start));
    if (chords.isEmpty) return null;
    final beatTimes = _beatGrid(song.beats, songLength);
    final items = _itemsOf(chords, beatTimes);
    if (items.every((item) => item.isNoChord)) return null;
    return ChordTimeline._(
      items,
      beatTimes,
      ChordKey(song.keyPitchClass, isMinor: song.isMinorKey),
    );
  }

  final List<TimelineChord> items;

  /// The start of every beat, then the end of the song.
  final List<Duration> _beatTimes;
  final ChordKey key;

  int get beatCount => _beatTimes.length - 1;

  Duration timeOfBeat(int beat) => _beatTimes[beat.clamp(0, beatCount)];

  /// The other way round than [beatAt].
  Duration timeAtBeat(double beat) {
    final whole = beat.floor();
    final start = timeOfBeat(whole);
    return start + (timeOfBeat(whole + 1) - start) * (beat - whole);
  }

  /// The beat at [position] with the share of it that has passed: 4.5 = half of the fifth beat.
  double beatAt(Duration position) => _beatAt(_beatTimes, position);

  /// The index in [items] of the chord at [position]; the last one after the end.
  int indexAt(Duration position) =>
      _lastAtOrBefore(items.length, (i) => items[i].chord.start, position);

  /// What comes after item [index]; the silence at the end is not "next".
  TimelineChord? nextOf(int index) {
    if (index + 1 >= items.length) return null;
    final next = items[index + 1];
    return next.isNoChord && index + 2 == items.length ? null : next;
  }
}

/// Without beats from the analysis: 100 a minute.
const Duration _fallbackBeat = Duration(milliseconds: 600);

/// Beats closer together than this (300 a minute) are a mistake of the analysis.
const Duration _shortestBeat = Duration(milliseconds: 200);

/// Beats further apart than this (30 a minute) have others missing between them.
const Duration _longestBeat = Duration(seconds: 2);

/// The last of [count] sorted times that is at or before [position]; 0 when all are later.
int _lastAtOrBefore(int count, Duration Function(int index) timeOf, Duration position) {
  var low = 0;
  var high = count - 1;
  while (low < high) {
    final middle = (low + high + 1) >> 1;
    timeOf(middle) <= position ? low = middle : high = middle - 1;
  }
  return low;
}

/// [beats] without doubles and holes, and carried on to both ends of the song.
List<Duration> _beatGrid(List<Duration> beats, Duration songLength) {
  final found = <Duration>[];
  for (final beat in [...beats]..sort()) {
    if (beat < Duration.zero || beat >= songLength) continue;
    if (found.isEmpty || beat - found.last >= _shortestBeat) found.add(beat);
  }
  final gaps = [
    for (var i = 1; i < found.length; i++)
      if (found[i] - found[i - 1] <= _longestBeat) found[i] - found[i - 1],
  ]..sort();
  final period = gaps.isEmpty ? _fallbackBeat : gaps[gaps.length ~/ 2];
  final grid = [Duration.zero];
  for (final mark in [...found, songLength]) {
    // Evenly filled up to the next known time; what is nearer than half a beat is the same beat.
    final from = grid.last;
    final steps = ((mark - from).inMicroseconds / period.inMicroseconds).round();
    if (steps == 0) {
      if (mark == songLength && grid.length > 1) grid.last = mark;
      if (mark == songLength && grid.length == 1) grid.add(mark);
      continue;
    }
    for (var step = 1; step <= steps; step++) {
      grid.add(from + (mark - from) * (step / steps));
    }
  }
  return grid;
}

double _beatAt(List<Duration> beatTimes, Duration position) {
  final beat = _lastAtOrBefore(beatTimes.length - 1, (i) => beatTimes[i], position);
  final start = beatTimes[beat];
  final length = beatTimes[beat + 1] - start;
  return beat + ((position - start).inMicroseconds / length.inMicroseconds).clamp(0.0, 1.0);
}

/// A chord or a hole shorter than this is a mistake of the analysis.
const double _shortestChordBeats = 0.25;

/// Every chord at its real start. What is too short goes to the chord before it.
List<TimelineChord> _itemsOf(List<SongChord> chords, List<Duration> beatTimes) {
  final songEnd = beatTimes.last;
  bool isTooShort(Duration start, Duration end) =>
      _beatAt(beatTimes, end) - _beatAt(beatTimes, start) < _shortestChordBeats;

  // Where something new starts; it lasts until the next start.
  final starts = <({Duration at, SongChord? chord})>[];
  void add(Duration at, SongChord? chord) {
    if (starts.isEmpty) {
      starts.add((at: Duration.zero, chord: chord));
    } else if (!_isSameChord(starts.last.chord, chord)) {
      starts.add((at: at, chord: chord));
    }
  }

  var filledUntil = Duration.zero;
  for (final (index, chord) in chords.indexed) {
    final start = chord.start < Duration.zero ? Duration.zero : chord.start;
    var end = chord.end < songEnd ? chord.end : songEnd;
    if (index + 1 < chords.length && chords[index + 1].start < end) end = chords[index + 1].start;
    if (end <= start || isTooShort(start, end)) continue;
    if (!isTooShort(filledUntil, start)) add(filledUntil, null);
    add(start, chord);
    filledUntil = end;
  }
  if (starts.isEmpty || !isTooShort(filledUntil, songEnd)) add(filledUntil, null);

  return [
    for (final (index, (:at, :chord)) in starts.indexed)
      _item(chord, at, index + 1 < starts.length ? starts[index + 1].at : songEnd, beatTimes),
  ];
}

TimelineChord _item(SongChord? chord, Duration start, Duration end, List<Duration> beatTimes) {
  final startBeat = _beatAt(beatTimes, start);
  final endBeat = _beatAt(beatTimes, end);
  // Half-way between two beats is the earlier box.
  int nearestBox(double beat) => (beat - 0.5).ceil();
  return TimelineChord(
    chord: SongChord(
      start: start,
      end: end,
      rootPitchClass: chord == null ? null : pitchClass(chord.rootPitchClass!),
      quality: chord?.quality ?? '',
      bassPitchClass: chord?.bassPitchClass,
    ),
    startBeat: startBeat,
    endBeat: endBeat,
    firstBox: nearestBox(startBeat),
    boxCount: nearestBox(endBeat) - nearestBox(startBeat),
  );
}

bool _isSameChord(SongChord? a, SongChord? b) =>
    a?.rootPitchClass == b?.rootPitchClass &&
    a?.quality == b?.quality &&
    a?.bassPitchClass == b?.bassPitchClass;
