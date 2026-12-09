import 'dart:math';

import '../../platform/models.dart' show SongChord, SongChords;
import 'chord_names.dart';
import 'chord_quality.dart';

/// One chord (or a part without one) on the song's beats.
class TimelineChord {
  const TimelineChord({required this.chord, required this.firstBeat, required this.beatCount});

  /// Its start and end are the times of its beats.
  final SongChord chord;
  final int firstBeat;

  /// At least 1.
  final int beatCount;

  int get endBeat => firstBeat + beatCount;
  bool get isNoChord => chord.rootPitchClass == null;
}

/// A song's chords laid on its beats, whatever the analysis gave: no holes, no overlaps, from the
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
    final items = _onBeats(chords, beatTimes);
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

  /// The beat at [position] with the share of it that has passed: 4.5 = half of the fifth beat.
  double beatAt(Duration position) {
    final beat = _lastAtOrBefore(beatCount, (i) => _beatTimes[i], position);
    final start = _beatTimes[beat];
    final length = _beatTimes[beat + 1] - start;
    return beat + ((position - start).inMicroseconds / length.inMicroseconds).clamp(0.0, 1.0);
  }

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
  final gaps = [for (var i = 1; i < found.length; i++) found[i] - found[i - 1]]..sort();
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

/// Every chord starts on its nearest beat. One that gets no beat (shorter than about half of one)
/// is left out.
List<TimelineChord> _onBeats(List<SongChord> chords, List<Duration> beatTimes) {
  final beatCount = beatTimes.length - 1;
  int nearestBeat(Duration time) {
    final beat = _lastAtOrBefore(beatTimes.length, (i) => beatTimes[i], time);
    if (beat == beatCount) return beat;
    return time - beatTimes[beat] <= beatTimes[beat + 1] - time ? beat : beat + 1;
  }

  final chordOfBeat = List<SongChord?>.filled(beatCount, null);
  for (final (index, chord) in chords.indexed) {
    final nextStart = index + 1 < chords.length ? chords[index + 1].start : chord.end;
    final end = chord.end < nextStart ? chord.end : nextStart;
    for (var beat = nearestBeat(chord.start); beat < min(beatCount, nearestBeat(end)); beat++) {
      chordOfBeat[beat] = chord;
    }
  }
  final items = <TimelineChord>[];
  var first = 0;
  for (var beat = 1; beat <= beatCount; beat++) {
    if (beat < beatCount && _isSameChord(chordOfBeat[beat], chordOfBeat[first])) continue;
    final chord = chordOfBeat[first];
    items.add(
      TimelineChord(
        chord: SongChord(
          start: beatTimes[first],
          end: beatTimes[beat],
          rootPitchClass: chord == null ? null : pitchClass(chord.rootPitchClass!),
          quality: chord?.quality ?? '',
          bassPitchClass: chord?.bassPitchClass,
        ),
        firstBeat: first,
        beatCount: beat - first,
      ),
    );
    first = beat;
  }
  return items;
}

bool _isSameChord(SongChord? a, SongChord? b) =>
    a?.rootPitchClass == b?.rootPitchClass &&
    a?.quality == b?.quality &&
    a?.bassPitchClass == b?.bassPitchClass;
