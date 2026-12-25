import 'dart:math';

import 'package:collection/collection.dart';

import '../../platform/models.dart' show SongChord, SongChords;
import 'beat_grid.dart';
import 'chord_names.dart';
import 'chord_quality.dart';

const int _minorThird = 3;
const int _majorThird = 4;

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

  /// For words such as "4 beats": its boxes in the table, as the count of beats left; a short chord
  /// still has one.
  int get wholeBeats => max(1, boxCount);
  int get endBox => firstBox + boxCount;
  bool get isNoChord => chord.rootPitchClass == null;

  /// Null for a chord with neither third (sus, 5).
  bool? get isMinor {
    final notes = ChordQuality.of(chord.quality).pitchClasses;
    if (notes.contains(_majorThird)) return false;
    return notes.contains(_minorThird) ? true : null;
  }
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
    ];
    // Keeps the order of equal starts: the last chord there is the one shown.
    mergeSort(chords, compare: (a, b) => a.start.compareTo(b.start));
    if (chords.isEmpty) return null;
    final beatTimes = beatGrid(song.beats, songLength);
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
